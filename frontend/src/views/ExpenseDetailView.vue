<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'

import IconGlyph from '../components/IconGlyph.vue'
import { api } from '../services/api'
import { useAuthStore } from '../stores/auth'
import { formatCurrency, formatShortDate } from '../utils/format'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()

const status = ref('idle')
const error = ref('')
const record = ref(null)

const recordType = computed(() => String(route.params.recordType || 'item'))
const recordId = computed(() => Number(route.params.id))
const editQuery = computed(() => ({
  kind: recordType.value === 'collection' ? 'collection' : 'item',
  id: recordId.value,
}))
const quickEntryQuery = computed(() => ({
  kind: 'item',
  collectionId: recordId.value,
}))
const detailRows = computed(() => {
  if (!record.value) return []

  if (recordType.value === 'collection') {
    return [
      { label: 'Collection', value: record.value.name },
      { label: 'Expense', value: formatCurrency(record.value.total || 0) },
      { label: 'Items', value: String(record.value.items_count || record.value.expense_items?.length || 0) },
    ]
  }

    return [
      { label: 'Expense', value: formatCurrency(record.value.amount || 0) },
      { label: 'Merchant', value: record.value.merchant || 'Not set' },
      { label: 'Date', value: formatShortDate(record.value.expense_date) },
      { label: 'Category', value: record.value.category?.name || 'Uncategorized' },
    { label: 'Collection', value: record.value.collection?.name || 'No collection' },
  ]
})

async function loadRecord() {
  if (!auth.activeLedgerId || !recordId.value) {
    record.value = null
    return
  }

  status.value = 'loading'
  error.value = ''

  try {
    record.value =
      recordType.value === 'collection'
        ? await api.getCollection(auth.activeLedgerId, recordId.value)
        : await api.getItem(auth.activeLedgerId, recordId.value)
  } catch (loadError) {
    error.value = loadError instanceof Error ? loadError.message : 'Unable to load expense details'
  } finally {
    status.value = 'ready'
  }
}

function goHome() {
  router.push({ name: 'expense' })
}

onMounted(loadRecord)
watch([() => auth.activeLedgerId, () => route.params.recordType, () => route.params.id], loadRecord)
</script>

<template>
  <div class="detail-screen">
    <header class="detail-header">
      <button class="detail-header__icon" type="button" aria-label="Back to expense home" @click="goHome">
        <IconGlyph name="back" :size="18" />
      </button>
      <div class="detail-header__copy">
        <p>{{ recordType === 'collection' ? 'Collection' : 'Expense' }}</p>
        <strong>{{ auth.activeLedger?.name || 'Ledger' }}</strong>
      </div>
      <RouterLink class="detail-header__icon" :to="{ name: 'editor', query: editQuery }" aria-label="Edit entry">
        <IconGlyph name="editor" :size="18" />
      </RouterLink>
    </header>

    <section v-if="status === 'loading'" class="detail-panel detail-panel--empty">
      <h3>Loading</h3>
      <p>Fetching the latest record.</p>
    </section>

    <section v-else-if="error" class="detail-panel detail-panel--empty">
      <h3>Unable to load</h3>
      <p>{{ error }}</p>
    </section>

    <div v-else-if="record" class="detail-scroll">
      <section class="detail-stack">
        <div class="detail-hero">
          <span class="detail-hero__eyebrow">{{ recordType === 'collection' ? 'Collection' : record.category?.name || 'Expense' }}</span>
          <h1>{{ recordType === 'collection' ? (record.name || record.title) : (record.merchant || 'Unknown merchant') }}</h1>
          <strong>{{ formatCurrency(record.amount || record.total) }}</strong>
        </div>

        <div class="detail-panel detail-panel--grid">
          <div v-for="row in detailRows" :key="row.label" class="detail-metric">
            <span>{{ row.label }}</span>
            <strong>{{ row.value }}</strong>
          </div>
        </div>

        <div v-if="recordType === 'collection'" class="detail-panel">
          <div class="detail-panel__head">
            <div>
              <p>Quick entry</p>
              <h2>Add expense</h2>
            </div>
            <RouterLink class="detail-action" :to="{ name: 'editor', query: quickEntryQuery }">Add expense</RouterLink>
          </div>
        </div>

        <div v-if="record.notes" class="detail-panel">
          <p class="detail-label">Notes</p>
          <p class="detail-notes">{{ record.notes }}</p>
        </div>

        <div v-if="record.receipt_urls?.length" class="detail-panel">
          <p class="detail-label">Receipt</p>
          <img class="detail-image" :src="record.receipt_urls[0]" alt="Receipt attachment" />
        </div>

        <div v-if="recordType === 'collection' && record.expense_items?.length" class="detail-panel">
          <div class="detail-panel__head">
            <div>
              <p>Items</p>
              <h2>{{ record.expense_items.length }} expenses</h2>
            </div>
          </div>

          <div class="detail-list">
            <RouterLink
              v-for="item in record.expense_items"
              :key="item.id"
              class="detail-list__row"
              :to="{ name: 'expense-detail', params: { recordType: 'item', id: item.id } }"
            >
              <div>
                <strong>{{ item.merchant || 'Unknown merchant' }}</strong>
                <span>{{ item.category?.icon }} {{ item.category?.name }} · {{ formatShortDate(item.expense_date) }}</span>
              </div>
              <em>{{ formatCurrency(item.amount) }}</em>
            </RouterLink>
          </div>
        </div>
      </section>
    </div>

    <section v-else class="detail-panel detail-panel--empty">
      <h3>Record not found</h3>
      <p>This entry is missing or belongs to a different ledger.</p>
    </section>
  </div>
</template>

<style scoped>
.detail-screen {
  min-height: 100%;
  height: 100%;
  display: flex;
  flex-direction: column;
  background:
    radial-gradient(circle at top, rgba(255, 198, 88, 0.14), transparent 28%),
    linear-gradient(180deg, #121214 0%, #0b0b0d 100%);
  color: #f7f4ef;
  padding:
    12px
    10px
    max(14px, calc(14px + env(safe-area-inset-bottom)));
  overflow: hidden;
}

.detail-header {
  display: grid;
  grid-template-columns: 38px minmax(0, 1fr) 38px;
  gap: 10px;
  align-items: center;
  margin-bottom: 12px;
}

.detail-scroll {
  flex: 1 1 auto;
  min-height: 0;
  overflow-y: auto;
  overscroll-behavior: contain;
  padding-bottom: 10px;
}

.detail-header__icon {
  width: 38px;
  height: 38px;
  border-radius: 999px;
  display: grid;
  place-items: center;
  border: 1px solid rgba(255, 255, 255, 0.1);
  background: rgba(255, 255, 255, 0.04);
  color: inherit;
}

.detail-header__copy p {
  margin: 0;
  font-size: 0.68rem;
  color: rgba(255, 255, 255, 0.56);
  text-transform: uppercase;
  letter-spacing: 0.08em;
}

.detail-header__copy strong {
  display: block;
  margin-top: 2px;
  font-size: 0.9rem;
}

.detail-stack {
  display: grid;
  gap: 10px;
}

.detail-hero,
.detail-panel {
  border-radius: 22px;
  padding: 14px;
  background: rgba(26, 26, 29, 0.96);
  border: 1px solid rgba(255, 255, 255, 0.08);
}

.detail-hero__eyebrow,
.detail-label,
.detail-panel__head p {
  margin: 0;
  color: rgba(255, 255, 255, 0.56);
  font-size: 0.68rem;
  letter-spacing: 0.08em;
  text-transform: uppercase;
}

.detail-hero h1,
.detail-panel__head h2 {
  margin: 6px 0 0;
  font-size: 1.15rem;
}

.detail-hero strong {
  display: block;
  margin-top: 10px;
  font-size: 1.7rem;
  color: #ffcf68;
}

.detail-panel--grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 8px;
}

.detail-metric {
  border-radius: 16px;
  background: rgba(255, 255, 255, 0.04);
  padding: 10px;
}

.detail-metric span,
.detail-list__row span {
  display: block;
  color: rgba(255, 255, 255, 0.6);
  font-size: 0.74rem;
}

.detail-metric strong {
  display: block;
  margin-top: 4px;
  font-size: 0.9rem;
}

.detail-panel__head {
  display: flex;
  justify-content: space-between;
  gap: 12px;
  align-items: center;
}

.detail-action {
  min-height: 38px;
  padding: 0 14px;
  border-radius: 999px;
  display: inline-flex;
  align-items: center;
  justify-content: center;
  background: linear-gradient(180deg, #ffd15c 0%, #f2b641 100%);
  color: #17120a;
  font-weight: 800;
  font-size: 0.84rem;
  text-decoration: none;
}

.detail-notes {
  margin: 8px 0 0;
  color: rgba(255, 255, 255, 0.86);
  font-size: 0.88rem;
}

.detail-image {
  width: 100%;
  margin-top: 8px;
  border-radius: 16px;
  object-fit: cover;
}

.detail-list {
  display: grid;
  gap: 8px;
  margin-top: 12px;
}

.detail-list__row {
  display: flex;
  justify-content: space-between;
  gap: 12px;
  align-items: center;
  border-radius: 16px;
  padding: 10px 12px;
  background: rgba(255, 255, 255, 0.04);
  color: inherit;
  text-decoration: none;
}

.detail-list__row strong,
.detail-list__row em {
  font-style: normal;
  font-size: 0.92rem;
}

.detail-panel--empty {
  text-align: center;
}

.detail-panel--empty h3,
.detail-panel--empty p {
  margin: 0;
}

@media (max-width: 380px) {
  .detail-screen {
    padding-inline: 8px;
  }

  .detail-panel--grid {
    grid-template-columns: 1fr;
  }
}
</style>
