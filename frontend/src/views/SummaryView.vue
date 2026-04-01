<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { useRouter } from 'vue-router'

import DonutChart from '../components/DonutChart.vue'
import IconGlyph from '../components/IconGlyph.vue'
import LedgerSwitcher from '../components/LedgerSwitcher.vue'
import MetricCard from '../components/MetricCard.vue'
import { api } from '../services/api'
import { useAuthStore } from '../stores/auth'
import { useCatalogStore } from '../stores/catalog'
import { useRecordsStore } from '../stores/records'
import { formatCurrency, formatMonthLabel, monthKeyFromDate, shiftMonth } from '../utils/format'

const router = useRouter()
const auth = useAuthStore()
const catalog = useCatalogStore()
const records = useRecordsStore()

const summary = computed(() => records.summary)
const categories = computed(() => records.categoryBreakdown)
const monthLabel = computed(() => formatMonthLabel(records.month))
const recordCount = computed(() => records.combinedList.items.length)
const activeLedger = computed(() => auth.activeLedger)
const canManageMembers = computed(() => activeLedger.value?.role === 'owner')

const members = ref([])
const membersStatus = ref('idle')
const membersError = ref('')
const memberForm = reactive({ email: '' })
const ledgerForm = reactive({ name: '' })
const ledgerError = ref('')

async function loadMembers() {
  if (!auth.activeLedgerId || !canManageMembers.value) {
    members.value = []
    return
  }

  membersStatus.value = 'loading'
  membersError.value = ''

  try {
    members.value = await api.listLedgerMembers(auth.activeLedgerId)
  } catch (error) {
    membersError.value = error instanceof Error ? error.message : 'Failed to load members'
  } finally {
    membersStatus.value = 'ready'
  }
}

async function refreshLedgerData() {
  if (!auth.activeLedgerId) {
    return
  }

  await Promise.all([catalog.bootstrap(), records.bootstrap(), loadMembers()])
}

onMounted(async () => {
  await refreshLedgerData()
})

async function moveMonth(delta) {
  const nextMonth = shiftMonth(records.month || monthKeyFromDate(), delta)
  await records.loadSummary(nextMonth)
}

function openCombined(search = '') {
  router.push({
    name: 'combined',
    query: search ? { search } : undefined,
  })
}

async function handleLedgerChange(ledgerId) {
  auth.setActiveLedger(ledgerId)
  catalog.reset()
  records.reset()
  await refreshLedgerData()
}

async function handleSetDefault() {
  if (!auth.activeLedgerId) {
    return
  }

  await auth.setDefaultLedger(auth.activeLedgerId)
}

async function createLedger() {
  ledgerError.value = ''
  if (!ledgerForm.name.trim()) {
    return
  }

  try {
    await auth.createLedger({ name: ledgerForm.name.trim() })
    ledgerForm.name = ''
    catalog.reset()
    records.reset()
    await refreshLedgerData()
  } catch (error) {
    ledgerError.value = error instanceof Error ? error.message : 'Unable to create ledger'
  }
}

async function addMember() {
  membersError.value = ''
  if (!memberForm.email.trim() || !auth.activeLedgerId) {
    return
  }

  try {
    await api.addLedgerMember(auth.activeLedgerId, { email: memberForm.email.trim() })
    memberForm.email = ''
    await loadMembers()
  } catch (error) {
    membersError.value = error instanceof Error ? error.message : 'Unable to add member'
  }
}

async function removeMember(userId) {
  if (!auth.activeLedgerId) {
    return
  }

  await api.removeLedgerMember(auth.activeLedgerId, userId)
  await loadMembers()
}
</script>

<template>
  <div class="page-stack">
    <section class="hero-card summary-hero">
      <div class="section-head">
        <div>
          <p class="month-switcher__title">{{ activeLedger?.name || 'No ledger selected' }}</p>
          <p class="month-switcher__subtitle">Signed in as {{ auth.displayName }}</p>
        </div>
      </div>

      <LedgerSwitcher
        v-if="auth.ledgers.length"
        :ledgers="auth.ledgers"
        :active-ledger-id="auth.activeLedgerId"
        :can-set-default="true"
        @select-ledger="handleLedgerChange"
        @set-default="handleSetDefault"
      />

      <div class="inline-actions">
        <button class="button-secondary" type="button" @click="openCombined()">Open combined list</button>
        <button class="button" type="button" @click="router.push({ name: 'editor' })">
          <IconGlyph name="plus" :size="18" />
          Add expense
        </button>
      </div>
    </section>

    <section class="surface page-section">
      <div class="section-head">
        <div>
          <h2>Ledger setup</h2>
          <p>Create ledgers for separate books and share them with other users.</p>
        </div>
      </div>

      <form class="tool-row" @submit.prevent="createLedger">
        <label class="field" style="flex: 1 1 220px">
          <span class="field__label">New ledger name</span>
          <input v-model="ledgerForm.name" class="input" type="text" name="ledger_name" placeholder="Family, Travel, Business..." />
        </label>
        <button class="button" type="submit">Create ledger</button>
      </form>

      <p v-if="ledgerError" class="field__hint" style="color: var(--danger)">{{ ledgerError }}</p>

      <div v-if="canManageMembers" class="page-section">
        <div class="section-head">
          <div>
            <h3>Members</h3>
            <p>Owner can add or remove members for the current ledger.</p>
          </div>
        </div>

        <form class="tool-row" @submit.prevent="addMember">
          <label class="field" style="flex: 1 1 220px">
            <span class="field__label">User email</span>
            <input v-model="memberForm.email" class="input" type="email" name="member_email" placeholder="friend@example.com" />
          </label>
          <button class="button-secondary" type="submit">Add member</button>
        </form>

        <p v-if="membersError" class="field__hint" style="color: var(--danger)">{{ membersError }}</p>

        <div v-if="members.length" class="record-list">
          <article v-for="member in members" :key="member.id" class="record-card">
            <div class="record-card__content">
              <div class="record-card__heading">
                <strong>{{ member.name }}</strong>
                <span>{{ member.role }}</span>
              </div>
              <p>{{ member.email }}</p>
            </div>

            <div class="record-card__meta">
              <button
                v-if="member.role !== 'owner'"
                class="button-secondary"
                type="button"
                @click="removeMember(member.id)"
              >
                Remove
              </button>
            </div>
          </article>
        </div>

        <div v-else-if="membersStatus === 'ready'" class="state-card">
          <h3>No extra members</h3>
          <p>This ledger is still only accessible to the owner.</p>
        </div>
      </div>
    </section>

    <section class="hero-card">
      <div class="month-switcher">
        <div>
          <p class="month-switcher__title">{{ monthLabel }}</p>
          <p class="month-switcher__subtitle">
            {{ records.summarySource === 'cache' ? 'Showing cached summary' : 'Live summary from the API' }}
          </p>
        </div>

        <div class="month-switcher__actions">
          <button class="icon-button" type="button" @click="moveMonth(-1)">
            <IconGlyph name="chevronLeft" :size="18" />
          </button>
          <button class="icon-button" type="button" @click="moveMonth(1)">
            <IconGlyph name="chevronRight" :size="18" />
          </button>
        </div>
      </div>
    </section>

    <section class="metric-grid">
      <MetricCard label="Month total" :value="summary ? formatCurrency(summary.total, summary.currency) : '$0.00'" meta="Spending so far">
        <template #icon>
          <IconGlyph name="summary" :size="18" />
        </template>
      </MetricCard>

      <MetricCard label="Categories" :value="String(categories.length)" meta="Tracked buckets">
        <template #icon>
          <IconGlyph name="category" :size="18" />
        </template>
      </MetricCard>

      <MetricCard label="Records" :value="String(recordCount)" :meta="`Source: ${records.listSource}`">
        <template #icon>
          <IconGlyph name="list" :size="18" />
        </template>
      </MetricCard>
    </section>

    <section class="surface page-section">
      <div class="section-head">
        <div>
          <h2>Category breakdown</h2>
          <p>Tap a row to jump into the combined feed for that category.</p>
        </div>
      </div>

      <DonutChart v-if="summary" :categories="categories" :total="summary.total" :currency="summary.currency" />

      <div v-else class="state-card">
        <h3>No summary yet</h3>
        <p>Add a few items and the monthly category chart will render here.</p>
      </div>
    </section>

    <section class="surface page-section">
      <div class="section-head">
        <div>
          <h3>Top categories</h3>
          <p>{{ categories.length }} tracked categories for the selected month.</p>
        </div>
      </div>

      <div v-if="categories.length" class="record-list">
        <button
          v-for="category in categories"
          :key="category.category_id"
          class="record-card"
          type="button"
          @click="openCombined(category.name)"
        >
          <div class="record-card__icon">
            <IconGlyph name="category" :size="18" />
          </div>

          <div class="record-card__content">
            <div class="record-card__heading">
              <strong>{{ category.name }}</strong>
              <span>{{ category.percentage }}%</span>
            </div>
            <p>Share of the current month total</p>
          </div>

          <div class="record-card__meta">
            <strong>{{ formatCurrency(category.total, summary?.currency || 'USD') }}</strong>
            <span>{{ category.icon }}</span>
          </div>
        </button>
      </div>

      <div v-else class="state-card">
        <h3>Nothing to show yet</h3>
        <p>The feed is waiting for your first expense entry.</p>
      </div>
    </section>
  </div>
</template>
