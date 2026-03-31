<script setup>
import { computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'

import DonutChart from '../components/DonutChart.vue'
import IconGlyph from '../components/IconGlyph.vue'
import MetricCard from '../components/MetricCard.vue'
import { useRecordsStore } from '../stores/records'
import { formatCurrency, formatMonthLabel, monthKeyFromDate, shiftMonth } from '../utils/format'

const router = useRouter()
const records = useRecordsStore()

const summary = computed(() => records.summary)
const categories = computed(() => records.categoryBreakdown)
const monthLabel = computed(() => formatMonthLabel(records.month))
const recordCount = computed(() => records.combinedList.items.length)

onMounted(async () => {
  if (!records.summary) {
    await records.loadSummary(records.month)
  }

  if (!records.combinedList.items.length) {
    await records.loadCombinedList({ page: 1 })
  }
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
</script>

<template>
  <div class="page-stack">
    <section class="hero-card summary-hero">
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

      <div class="inline-actions">
        <button class="button-secondary" type="button" @click="openCombined()">Open combined list</button>
        <button class="button" type="button" @click="router.push({ name: 'editor' })">
          <IconGlyph name="plus" :size="18" />
          Add expense
        </button>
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
