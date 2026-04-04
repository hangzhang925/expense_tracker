<script setup>
import { onBeforeUnmount, onMounted, ref, watch } from 'vue'
import * as echarts from 'echarts'

const props = defineProps({
  categories: {
    type: Array,
    default: () => [],
  },
})

const chartEl = ref(null)
let chart = null

function renderChart() {
  if (!chartEl.value) {
    return
  }

  if (!chart) {
    chart = echarts.init(chartEl.value)
  }

  chart.setOption({
    backgroundColor: 'transparent',
    tooltip: {
      trigger: 'item',
      backgroundColor: '#17181b',
      borderColor: 'rgba(255,255,255,0.08)',
      textStyle: { color: '#f5f4f1' },
    },
    series: [
      {
        type: 'pie',
        radius: ['54%', '78%'],
        avoidLabelOverlap: true,
        label: {
          color: '#f5f4f1',
          formatter: '{b|{b}}\n{c|{d}%}',
          rich: {
            b: { fontSize: 12, fontWeight: 700, color: '#f5f4f1' },
            c: { fontSize: 11, color: '#9798a4' },
          },
        },
        labelLine: {
          lineStyle: { color: 'rgba(255,255,255,0.16)' },
        },
        itemStyle: {
          borderWidth: 2,
          borderColor: '#0f1012',
        },
        data: props.categories.map((category, index) => ({
          name: category.name,
          value: Number(category.total || 0),
          itemStyle: {
            color: ['#ffd45f', '#7ca6ff', '#ff8a65', '#46c182', '#d48cff', '#7ae1d8'][index % 6],
          },
        })),
      },
    ],
  })

  chart.resize()
}

onMounted(() => {
  renderChart()
  window.addEventListener('resize', renderChart)
})

onBeforeUnmount(() => {
  window.removeEventListener('resize', renderChart)
  chart?.dispose()
  chart = null
})

watch(() => props.categories, renderChart, { deep: true })
</script>

<template>
  <div ref="chartEl" class="analytics-chart analytics-chart--pie"></div>
</template>
