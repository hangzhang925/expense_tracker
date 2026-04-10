<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRouter } from 'vue-router'

import AvatarBadge from '../components/AvatarBadge.vue'
import IconGlyph from '../components/IconGlyph.vue'
import { api } from '../services/api'
import { useAuthStore } from '../stores/auth'
import { formatCurrency, formatMonthLabel, formatShortDate, monthKeyFromDate, truncateDisplayText } from '../utils/format'

const router = useRouter()
const auth = useAuthStore()

const period = ref('month')
const sort = ref('date_desc')
const listMode = ref('grouped')
const monthCursor = ref(monthKeyFromDate())
const showLedgerPanel = ref(false)
const showCreateLedgerDialog = ref(false)
const showRenameLedgerDialog = ref(false)
const ledgerForm = reactive({ name: '' })
const renameLedgerForm = reactive({
  id: null,
  name: '',
})
const ledgerFeedback = ref('')
const ledgerBusy = ref(false)
const status = ref('idle')
const error = ref('')
const feedItems = ref([])
const summaryOverview = ref({
  totals: {
    expense: '0.00',
    items_count: 0,
    groups_count: 0,
  },
})

function asDate(value) {
  return value ? new Date(`${value}T00:00:00`) : null
}

function startOfWeek(date) {
  const copy = new Date(date)
  const day = copy.getDay()
  const diff = day === 0 ? -6 : 1 - day
  copy.setDate(copy.getDate() + diff)
  copy.setHours(0, 0, 0, 0)
  return copy
}

function endOfWeek(date) {
  const copy = startOfWeek(date)
  copy.setDate(copy.getDate() + 6)
  copy.setHours(23, 59, 59, 999)
  return copy
}

function endOfMonth(monthKey) {
  const date = new Date(`${monthKey}-01T00:00:00`)
  date.setMonth(date.getMonth() + 1)
  date.setDate(0)
  date.setHours(23, 59, 59, 999)
  return date
}

function sortFeed(records) {
  return [...records].sort((left, right) => {
    if (sort.value === 'amount_desc') return Number(right.amount || 0) - Number(left.amount || 0)
    return String(right.date || '').localeCompare(String(left.date || ''))
  })
}

function isRecordVisible(record) {
  const recordDate = asDate(record.date)
  if (!recordDate) return false

  const now = new Date()
  const monthStart = new Date(`${monthCursor.value}-01T00:00:00`)
  const monthEnd = endOfMonth(monthCursor.value)
  const weekStart = startOfWeek(now)
  const weekEnd = endOfWeek(now)
  const yearStart = new Date(now.getFullYear(), 0, 1)

  if (period.value === 'week') return recordDate >= weekStart && recordDate <= weekEnd
  if (period.value === 'ytd') return recordDate >= yearStart && recordDate <= now
  return recordDate >= monthStart && recordDate <= monthEnd
}

const visibleRecords = computed(() => {
  const filtered = feedItems.value.filter((record) => isRecordVisible(record))

  if (listMode.value === 'grouped') return sortFeed(filtered)

  return sortFeed(
    filtered.flatMap((record) => {
      if (record.record_type !== 'collection') return [record]

      const nested = (record.expense_items || []).filter((item) => isRecordVisible({ date: item.expense_date }))
      if (!nested.length) return [record]

      return [
        record,
        ...nested.map((item) => ({
          id: item.id,
          record_type: 'collection-item',
          parent_collection_id: record.id,
          parent_title: record.title,
          merchant: item.merchant,
          amount: Number(item.amount || 0),
          date: item.expense_date,
          category: item.category || null,
          notes: item.notes || '',
          user: item.user || null,
        })),
      ]
    }),
  )
})

const summaryMeta = computed(() => [
  `Expense: ${formatCurrency(summaryOverview.value.totals.expense)}`,
  `Collection: ${summaryOverview.value.totals.groups_count || 0}`,
])

function notePreview(notes) {
  return truncateDisplayText(notes, 5)
}

async function loadSummaryOverview() {
  if (!auth.activeLedgerId) {
    summaryOverview.value = { totals: { expense: '0.00', items_count: 0, groups_count: 0 } }
    return
  }

  summaryOverview.value = await api.getAnalyticsSummaryOverview(auth.activeLedgerId, {
    period_type: period.value,
    anchor_month: monthCursor.value,
  })
}

async function loadRecords() {
  if (!auth.activeLedgerId) {
    feedItems.value = []
    status.value = 'ready'
    error.value = ''
    return
  }

  status.value = 'loading'
  error.value = ''

  try {
    const response = await api.getCombinedList(auth.activeLedgerId, {
      page: 1,
      per_page: 100,
      sort: sort.value,
      view_mode: listMode.value,
    })
    feedItems.value = response.items || []
  } catch (loadError) {
    error.value = loadError instanceof Error ? loadError.message : 'Unable to load records'
  } finally {
    status.value = 'ready'
  }
}

async function createLedger() {
  const name = ledgerForm.name.trim()
  if (!name) {
    ledgerFeedback.value = 'Ledger name is required'
    return
  }

  ledgerBusy.value = true
  ledgerFeedback.value = ''
  try {
    await auth.createLedger({ name })
    closeCreateLedgerDialog()
    closeLedgerPanel()
    await Promise.all([loadSummaryOverview(), loadRecords()])
  } catch (ledgerError) {
    ledgerFeedback.value = ledgerError instanceof Error ? ledgerError.message : 'Unable to create ledger'
  } finally {
    ledgerBusy.value = false
  }
}

async function renameLedger() {
  const name = renameLedgerForm.name.trim()
  if (!name || !renameLedgerForm.id) {
    ledgerFeedback.value = 'Ledger name is required'
    return
  }

  ledgerBusy.value = true
  ledgerFeedback.value = ''
  try {
    await auth.updateLedger(renameLedgerForm.id, { name })
    closeRenameLedgerDialog()
    await Promise.all([loadSummaryOverview(), loadRecords()])
  } catch (ledgerError) {
    ledgerFeedback.value = ledgerError instanceof Error ? ledgerError.message : 'Unable to rename ledger'
  } finally {
    ledgerBusy.value = false
  }
}

async function chooseLedger(ledgerId) {
  auth.setActiveLedger(ledgerId)
  closeLedgerPanel()
  await Promise.all([loadSummaryOverview(), loadRecords()])
}

async function makeDefault(ledgerId) {
  ledgerBusy.value = true
  try {
    await auth.setDefaultLedger(ledgerId)
  } catch (ledgerError) {
    ledgerFeedback.value = ledgerError instanceof Error ? ledgerError.message : 'Unable to update default ledger'
  } finally {
    ledgerBusy.value = false
  }
}

function openLedgerPanel() {
  ledgerFeedback.value = ''
  showLedgerPanel.value = true
}

function closeLedgerPanel() {
  showLedgerPanel.value = false
  closeCreateLedgerDialog()
  closeRenameLedgerDialog()
}

function openCreateLedgerDialog() {
  ledgerForm.name = ''
  ledgerFeedback.value = ''
  showCreateLedgerDialog.value = true
}

function closeCreateLedgerDialog() {
  showCreateLedgerDialog.value = false
  ledgerForm.name = ''
  ledgerFeedback.value = ''
}

function openRenameLedgerDialog(ledger) {
  renameLedgerForm.id = ledger.id
  renameLedgerForm.name = ledger.name
  ledgerFeedback.value = ''
  showRenameLedgerDialog.value = true
}

function closeRenameLedgerDialog() {
  showRenameLedgerDialog.value = false
  renameLedgerForm.id = null
  renameLedgerForm.name = ''
  ledgerFeedback.value = ''
}

function openSettings() {
  router.push({ name: 'settings' })
}

function openRecord(record) {
  const type = record.record_type === 'collection-item' ? 'item' : record.record_type
  router.push({ name: 'expense-detail', params: { recordType: type, id: record.id } })
}

function shiftMonth(delta) {
  const [year, month] = monthCursor.value.split('-').map(Number)
  const date = new Date(year, month - 1 + delta, 1)
  monthCursor.value = `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}`
}

onMounted(async () => {
  await Promise.all([loadSummaryOverview(), loadRecords()])
})

watch(() => [auth.activeLedgerId, period.value, monthCursor.value, listMode.value], async () => {
  await Promise.all([loadSummaryOverview(), loadRecords()])
})

watch(sort, loadRecords)
</script>

<template>
  <div class="expense-page">
    <header class="expense-topbar">
      <button class="topbar-icon topbar-icon--ledger" type="button" aria-label="Open ledger manager" @click="openLedgerPanel">
        <IconGlyph name="ledger" :size="16" />
      </button>

      <button class="topbar-icon" type="button" aria-label="Open settings" @click="openSettings">
        <IconGlyph name="user" :size="18" />
      </button>
    </header>

    <section class="expense-summary">
      <div class="expense-summary__copy">
        <p class="expense-summary__eyebrow">Expenses</p>
        <h1>{{ auth.activeLedger?.name || 'No ledger yet' }}</h1>
      </div>

      <div class="expense-summary__toolbar">
        <div class="period-tabs">
          <button class="mini-tab" :class="{ 'is-active': period === 'month' }" type="button" @click="period = 'month'">Month</button>
          <button class="mini-tab" :class="{ 'is-active': period === 'week' }" type="button" @click="period = 'week'">Week</button>
          <button class="mini-tab" :class="{ 'is-active': period === 'ytd' }" type="button" @click="period = 'ytd'">YTD</button>
        </div>

        <div v-if="period === 'month'" class="month-bar">
          <button class="month-bar__button" type="button" @click="shiftMonth(-1)">
            <IconGlyph name="chevronLeft" :size="14" />
          </button>
          <span>{{ formatMonthLabel(monthCursor) }}</span>
          <button class="month-bar__button" type="button" @click="shiftMonth(1)">
            <IconGlyph name="chevronRight" :size="14" />
          </button>
        </div>
      </div>

      <div class="summary-card-compact">
        <div>
          <p class="summary-card-compact__label">Expense</p>
          <strong>{{ formatCurrency(summaryOverview.totals.expense) }}</strong>
        </div>
        <div class="summary-card-compact__meta">
          <span v-for="entry in summaryMeta" :key="entry">{{ entry }}</span>
        </div>
      </div>
    </section>

    <section class="expense-feed">
      <div class="expense-feed__header">
        <div>
          <h2>Expenses</h2>
        </div>

        <div class="expense-feed__actions">
          <button class="feed-chip" type="button" :class="{ 'is-active': listMode === 'flat' }" @click="listMode = listMode === 'grouped' ? 'flat' : 'grouped'">
            <IconGlyph name="stack" :size="15" />
          </button>
          <button class="feed-chip" type="button" @click="sort = sort === 'date_desc' ? 'amount_desc' : 'date_desc'">
            <IconGlyph name="sort" :size="15" />
            <span>{{ sort === 'date_desc' ? 'Time' : 'Amount' }}</span>
          </button>
        </div>
      </div>

      <div v-if="!auth.activeLedger" class="empty-panel">
        <h3>Create your first ledger</h3>
        <p>Open ledger manager to start.</p>
      </div>

      <div v-else-if="status === 'loading'" class="empty-panel">
        <h3>Loading</h3>
        <p>Pulling the latest expense records.</p>
      </div>

      <div v-else-if="error" class="empty-panel">
        <h3>Unable to load</h3>
        <p>{{ error }}</p>
      </div>

      <div v-else-if="visibleRecords.length" class="expense-feed__list">
        <button
          v-for="record in visibleRecords"
          :key="`${record.record_type}-${record.id}`"
          class="feed-row"
          :class="[
            `feed-row--${record.record_type}`,
            { 'feed-row--child': record.record_type === 'collection-item' },
          ]"
          type="button"
          @click="openRecord(record)"
        >
          <div class="feed-row__icon">
            <span v-if="record.record_type === 'collection'">◎</span>
            <span v-else>{{ record.category?.icon || '•' }}</span>
          </div>

          <div class="feed-row__body">
            <div class="feed-row__title">
              <strong>{{ record.category?.name || (record.record_type === 'collection' ? 'Collection' : 'Expense') }}</strong>
              <span>{{ formatShortDate(record.date) }}</span>
            </div>
            <div class="feed-row__meta">
              <span class="feed-row__category">{{ record.merchant || record.title || 'Unknown merchant' }}</span>
              <span v-if="record.notes" class="feed-row__notes">{{ notePreview(record.notes) }}</span>
              <span v-if="record.record_type === 'collection-item'" class="feed-row__parent">{{ record.parent_title }}</span>
              <span v-if="record.user" class="feed-row__creator">
                <AvatarBadge :user="record.user" size="xs" />
                <span>{{ record.user.name }}</span>
              </span>
            </div>
          </div>

          <div class="feed-row__amount">
            <strong>{{ formatCurrency(record.amount) }}</strong>
          </div>
        </button>
      </div>

      <div v-else class="empty-panel">
        <h3>No data</h3>
        <p>Create your first expense or collection.</p>
      </div>
    </section>

    <div v-if="showLedgerPanel" class="screen-sheet">
      <div class="screen-sheet__scrim" @click="closeLedgerPanel"></div>
      <section class="screen-sheet__panel">
        <header class="sheet-topbar">
          <button class="topbar-icon" type="button" aria-label="Close ledger manager" @click="closeLedgerPanel">
            <IconGlyph name="back" :size="18" />
          </button>
          <h2>Ledger</h2>
          <button class="topbar-icon" type="button" aria-label="Create ledger" @click="openCreateLedgerDialog">
            <IconGlyph name="plus" :size="18" />
          </button>
        </header>

        <div class="sheet-content">
          <div class="ledger-list">
            <article
              v-for="ledger in auth.ledgers"
              :key="ledger.id"
              class="ledger-card"
              :class="{ 'is-active': ledger.id === auth.activeLedgerId }"
            >
              <button class="ledger-card__surface" type="button" @click="chooseLedger(ledger.id)">
                <div class="ledger-card__title-row">
                  <strong>{{ ledger.name }}</strong>
                  <span v-if="ledger.is_default" class="ledger-tag">Default</span>
                </div>
                <p>{{ ledger.role === 'owner' ? 'Owned by you' : 'Shared with you' }}</p>
              </button>

              <div class="ledger-card__actions">
                <button v-if="ledger.role === 'owner'" class="text-button text-button--muted" type="button" @click="openRenameLedgerDialog(ledger)">Rename</button>
                <button v-if="!ledger.is_default" class="text-button" type="button" :disabled="ledgerBusy" @click="makeDefault(ledger.id)">Set default</button>
              </div>
            </article>
          </div>

          <div v-if="showCreateLedgerDialog || showRenameLedgerDialog" class="sheet-dialog-layer">
            <div class="sheet-dialog-layer__scrim" @click="closeCreateLedgerDialog(); closeRenameLedgerDialog()"></div>

            <section v-if="showCreateLedgerDialog" class="sheet-dialog">
              <div class="sheet-dialog__header">
                <div>
                  <p class="sheet-label">New ledger</p>
                  <h3>Create a ledger</h3>
                </div>
              </div>
              <label class="field">
                <span class="field__label">Ledger name</span>
                <input v-model="ledgerForm.name" class="input" type="text" maxlength="24" placeholder="Ledger name" />
              </label>
              <p v-if="ledgerFeedback" class="sheet-dialog__error">{{ ledgerFeedback }}</p>
              <button class="primary-button" type="button" :disabled="ledgerBusy" @click="createLedger">Create</button>
            </section>

            <section v-if="showRenameLedgerDialog" class="sheet-dialog">
              <div class="sheet-dialog__header">
                <div>
                  <p class="sheet-label">Ledger name</p>
                  <h3>Rename ledger</h3>
                </div>
              </div>
              <label class="field">
                <span class="field__label">Ledger name</span>
                <input v-model="renameLedgerForm.name" class="input" type="text" maxlength="24" placeholder="Ledger name" />
              </label>
              <p v-if="ledgerFeedback" class="sheet-dialog__error">{{ ledgerFeedback }}</p>
              <button class="primary-button" type="button" :disabled="ledgerBusy" @click="renameLedger">Save</button>
            </section>
          </div>
        </div>
      </section>
    </div>
  </div>
</template>

<style scoped>
.expense-page {
  min-height: calc(100dvh - 92px);
  background:
    radial-gradient(circle at top, rgba(255, 198, 88, 0.14), transparent 28%),
    linear-gradient(180deg, #121214 0%, #0b0b0d 100%);
  color: #f7f4ef;
  padding: 12px 10px 110px;
}

.expense-topbar,
.expense-feed__header,
.expense-feed__actions,
.expense-summary__toolbar,
.sheet-topbar {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
}

.expense-topbar {
  margin-bottom: 12px;
}

.feed-chip,
.mini-tab,
.topbar-icon,
.month-bar__button {
  border: 1px solid rgba(255, 255, 255, 0.08);
  background: rgba(255, 255, 255, 0.04);
  color: inherit;
}

.topbar-icon,
.month-bar__button {
  width: 36px;
  height: 36px;
  border-radius: 999px;
  display: grid;
  place-items: center;
}

.topbar-icon--ledger {
  justify-self: start;
}

.expense-summary {
  display: grid;
  gap: 10px;
}

.expense-summary__eyebrow,
.summary-card-compact__label,
.sheet-label {
  margin: 0;
  font-size: 0.68rem;
  text-transform: uppercase;
  letter-spacing: 0.08em;
  color: #ff9b73;
}

.expense-summary h1 {
  margin: 2px 0 0;
  font-size: 1.35rem;
}

.period-tabs {
  display: flex;
  gap: 6px;
}

.mini-tab {
  min-height: 32px;
  padding: 0 10px;
  border-radius: 999px;
  font-size: 0.74rem;
}

.mini-tab.is-active,
.feed-chip.is-active {
  background: linear-gradient(180deg, #ffd15c 0%, #f2b641 100%);
  color: #17120a;
}

.month-bar {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  font-size: 0.76rem;
  color: rgba(255, 255, 255, 0.72);
}

.summary-card-compact {
  display: flex;
  justify-content: space-between;
  gap: 12px;
  padding: 14px;
  border-radius: 20px;
  background: rgba(26, 26, 29, 0.96);
  border: 1px solid rgba(255, 255, 255, 0.06);
}

.summary-card-compact strong {
  display: block;
  margin-top: 4px;
  font-size: 1.4rem;
}

.summary-card-compact__meta {
  display: grid;
  gap: 4px;
  align-content: center;
  justify-items: end;
  font-size: 0.74rem;
  color: rgba(255, 255, 255, 0.62);
}

.expense-feed {
  display: grid;
  gap: 10px;
  margin-top: 14px;
}

.expense-feed__header h2 {
  margin: 0;
  font-size: 1.02rem;
}

.feed-chip {
  min-height: 34px;
  border-radius: 999px;
  padding: 0 10px;
  display: inline-flex;
  align-items: center;
  gap: 6px;
  font-size: 0.78rem;
}

.expense-feed__list {
  display: grid;
  gap: 8px;
}

.feed-row {
  width: 100%;
  border: 0;
  border-radius: 20px;
  padding: 12px;
  display: flex;
  align-items: center;
  gap: 10px;
  text-align: left;
  color: inherit;
}

.feed-row--collection {
  background: rgba(91, 127, 255, 0.13);
  border: 1px solid rgba(124, 166, 255, 0.18);
}

.feed-row--item {
  background: rgba(255, 170, 112, 0.11);
  border: 1px solid rgba(255, 138, 101, 0.16);
}

.feed-row--collection-item {
  background: rgba(255, 255, 255, 0.03);
  border: 1px solid rgba(255, 255, 255, 0.06);
}

.feed-row--child {
  margin-left: 12px;
  width: calc(100% - 12px);
}

.feed-row__icon {
  width: 38px;
  height: 38px;
  border-radius: 14px;
  display: grid;
  place-items: center;
  background: rgba(0, 0, 0, 0.18);
  flex-shrink: 0;
  font-size: 1rem;
}

.feed-row__body {
  flex: 1 1 auto;
  min-width: 0;
}

.feed-row__title,
.feed-row__meta,
.ledger-card__actions {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
}

.feed-row__title strong {
  font-size: 0.92rem;
}

.feed-row__title span,
.feed-row__meta,
.feed-row__amount span,
.feed-row__creator {
  font-size: 0.72rem;
  color: rgba(255, 255, 255, 0.62);
}

.feed-row__meta {
  margin-top: 4px;
}

.feed-row__category,
.feed-row__notes,
.feed-row__parent {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.feed-row__creator {
  display: inline-flex;
  align-items: center;
  gap: 6px;
}

.feed-row__amount {
  display: grid;
  justify-items: end;
  gap: 4px;
}

.feed-row__amount strong {
  font-size: 0.92rem;
}

.empty-panel,
.ledger-card,
.sheet-dialog {
  border-radius: 20px;
  background: rgba(26, 26, 29, 0.96);
  border: 1px solid rgba(255, 255, 255, 0.06);
  padding: 14px;
}

.empty-panel h3,
.empty-panel p,
.sheet-dialog__header h3 {
  margin: 0;
}

.ledger-list,
.sheet-content {
  display: grid;
  gap: 10px;
}

.ledger-card__surface {
  width: 100%;
  border: 0;
  background: transparent;
  color: inherit;
  text-align: left;
  padding: 0;
}

.ledger-card__title-row {
  display: flex;
  align-items: center;
  gap: 8px;
}

.ledger-tag {
  padding: 2px 8px;
  border-radius: 999px;
  background: rgba(255, 208, 103, 0.14);
  color: #ffcf68;
  font-size: 0.68rem;
}

.text-button,
.primary-button {
  border: 0;
  border-radius: 999px;
}

.text-button {
  min-height: 32px;
  padding: 0 10px;
  background: rgba(255, 255, 255, 0.06);
  color: #f7f4ef;
  font-size: 0.74rem;
}

.primary-button {
  min-height: 40px;
  padding: 0 14px;
  background: linear-gradient(180deg, #ffd15c 0%, #f2b641 100%);
  color: #17120a;
  font-weight: 800;
}

.field {
  display: grid;
  gap: 6px;
}

.field__label {
  font-size: 0.72rem;
  color: rgba(255, 255, 255, 0.62);
}

.input {
  min-height: 38px;
  border-radius: 14px;
  border: 1px solid rgba(255, 255, 255, 0.08);
  background: rgba(255, 255, 255, 0.04);
  color: inherit;
  padding: 0 12px;
}

.sheet-dialog__error {
  margin: 6px 0 0;
  color: #ff8e8e;
  font-size: 0.76rem;
}
</style>
