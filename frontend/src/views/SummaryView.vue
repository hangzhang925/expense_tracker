<script setup>
import { computed, onMounted, ref, watch } from 'vue'

import CategoryPieChart from '../components/CategoryPieChart.vue'
import IconGlyph from '../components/IconGlyph.vue'
import MonthSelector from '../components/MonthSelector.vue'
import TrendChart from '../components/TrendChart.vue'
import { api } from '../services/api'
import { useAuthStore } from '../stores/auth'
import { formatCurrency, monthKeyFromDate } from '../utils/format'

const auth = useAuthStore()

const trendMonth = ref(monthKeyFromDate())
const categoryMonth = ref(monthKeyFromDate())
const chartMode = ref('bar')
const compare = ref('none')
const months = ref(6)
const selectedCategoryId = ref('')

const filters = ref({
  categories: [{ id: null, name: 'All categories' }],
  compare_options: [],
  trend_windows: [],
})

const trend = ref({ series: [] })
const breakdown = ref({ total: '0.00', categories: [], period: null })
const loading = ref(false)
const error = ref('')

const categoryOptions = computed(() => filters.value.categories || [])
const activeCategoryId = computed(() => (selectedCategoryId.value ? Number(selectedCategoryId.value) : null))

async function loadFilters() {
  if (!auth.activeLedgerId) {
    return
  }

  filters.value = await api.getAnalyticsFilters(auth.activeLedgerId)
}

async function loadAnalytics() {
  if (!auth.activeLedgerId) {
    trend.value = { series: [] }
    breakdown.value = { total: '0.00', categories: [], period: null }
    return
  }

  loading.value = true
  error.value = ''

  try {
    const [trendPayload, breakdownPayload] = await Promise.all([
      api.getAnalyticsSpendingTrend(auth.activeLedgerId, {
        anchor_month: trendMonth.value,
        months: months.value,
        compare: compare.value,
        category_id: activeCategoryId.value,
      }),
      api.getAnalyticsCategoryBreakdown(auth.activeLedgerId, {
        period_type: 'month',
        anchor_month: categoryMonth.value,
        category_id: activeCategoryId.value,
      }),
    ])

    trend.value = trendPayload
    breakdown.value = breakdownPayload
  } catch (loadError) {
    error.value = loadError instanceof Error ? loadError.message : 'Unable to load summary analytics'
  } finally {
    loading.value = false
  }
}

onMounted(async () => {
  await loadFilters()
  await loadAnalytics()
})

watch(
  () => [auth.activeLedgerId, trendMonth.value, categoryMonth.value, chartMode.value, compare.value, months.value, selectedCategoryId.value],
  async () => {
    await loadAnalytics()
  },
)
</script>

<template>
  <div class="app-page">
    <header class="mobile-topbar mobile-topbar--spaced">
      <div class="expense-home__heading">
        <p class="expense-home__eyebrow">Summary</p>
        <h1 class="expense-home__title">{{ auth.activeLedger?.name || 'No ledger selected' }}</h1>
      </div>
    </header>

    <section v-if="!auth.activeLedger" class="empty-panel">
      <h3>No ledger selected</h3>
      <p>Create or open a ledger from the Expense tab to unlock the analytics summary.</p>
    </section>

    <section v-else class="summary-screen">
      <section class="detail-card">
        <div class="list-section__header">
          <div>
            <h3>Spending trend</h3>
            <p>Monthly expense view across the last {{ months }} months.</p>
          </div>

          <button class="sort-chip" type="button" @click="chartMode = chartMode === 'bar' ? 'line' : 'bar'">
            <IconGlyph :name="chartMode === 'bar' ? 'summary' : 'list'" :size="16" />
            <span>{{ chartMode === 'bar' ? 'Bar' : 'Line' }}</span>
          </button>
        </div>

        <MonthSelector v-model="trendMonth" title="Trend month" subtitle="Reusable month control for analytics" />

        <div class="analytics-toolbar">
          <label class="field">
            <span class="field__label">Compare</span>
            <select v-model="compare" class="select">
              <option v-for="option in filters.compare_options" :key="option.value" :value="option.value">{{ option.label }}</option>
            </select>
          </label>

          <label class="field">
            <span class="field__label">Window</span>
            <select v-model="months" class="select">
              <option v-for="option in filters.trend_windows" :key="option.value" :value="option.value">{{ option.label }}</option>
            </select>
          </label>
        </div>

        <label class="field">
          <span class="field__label">Category filter</span>
          <select v-model="selectedCategoryId" class="select">
            <option value="">All categories</option>
            <option v-for="category in categoryOptions.filter((entry) => entry.id)" :key="category.id" :value="String(category.id)">
              {{ category.name }}
            </option>
          </select>
        </label>

        <TrendChart v-if="trend.series?.length" :series="trend.series" :mode="chartMode" />
      </section>

      <section class="detail-card">
        <div class="list-section__header">
          <div>
            <h3>Category breakdown</h3>
            <p>{{ breakdown.period?.label || 'Selected month' }} total: {{ formatCurrency(breakdown.total) }}</p>
          </div>
        </div>

        <MonthSelector v-model="categoryMonth" title="Breakdown month" subtitle="Use the same month control everywhere" />

        <CategoryPieChart v-if="breakdown.categories?.length" :categories="breakdown.categories" />

        <div v-if="breakdown.categories?.length" class="summary-category-list">
          <div v-for="category in breakdown.categories" :key="category.category_id" class="summary-category-row">
            <div>
              <strong>{{ category.name }}</strong>
              <p>{{ category.percentage }}%</p>
            </div>
            <strong>{{ formatCurrency(category.total) }}</strong>
          </div>
        </div>
      </section>

      <section v-if="loading" class="empty-panel">
        <h3>Loading summary</h3>
        <p>Fetching trend and category analytics for this ledger.</p>
      </section>

      <section v-else-if="error" class="empty-panel">
        <h3>Unable to load summary</h3>
        <p>{{ error }}</p>
      </section>
    </section>
  </div>
</template>
