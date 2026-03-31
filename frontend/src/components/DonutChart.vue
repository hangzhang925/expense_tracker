<script setup>
import { computed } from 'vue'

const props = defineProps({
  categories: {
    type: Array,
    default: () => [],
  },
  total: {
    type: String,
    default: '0.00',
  },
  currency: {
    type: String,
    default: 'USD',
  },
})

const palette = ['#fb923c', '#22d3ee', '#a78bfa', '#34d399', '#f472b6', '#facc15']

const chartStyle = computed(() => {
  if (!props.categories.length) {
    return {
      background: 'conic-gradient(#334155 0 100%)',
    }
  }

  let cursor = 0
  const stops = props.categories
    .map((category, index) => {
      const start = cursor
      cursor += Number(category.percentage || 0)
      return `${palette[index % palette.length]} ${start}% ${cursor}%`
    })
    .join(', ')

  return {
    background: `conic-gradient(${stops})`,
  }
})
</script>

<template>
  <section class="donut-panel">
    <div class="donut-chart" :style="chartStyle">
      <div class="donut-chart__inner">
        <span class="donut-chart__label">Month total</span>
        <strong class="donut-chart__value">{{ total }}</strong>
        <span class="donut-chart__currency">{{ currency }}</span>
      </div>
    </div>

    <div class="donut-legend">
      <div v-for="(category, index) in categories" :key="category.category_id || category.name" class="donut-legend__item">
        <span class="donut-legend__swatch" :style="{ backgroundColor: palette[index % palette.length] }"></span>
        <div>
          <strong>{{ category.name }}</strong>
          <span>{{ category.percentage }}%</span>
        </div>
        <em>{{ category.total }}</em>
      </div>
    </div>
  </section>
</template>
