<script setup>
import { onBeforeUnmount, onMounted, ref, watch } from 'vue'
import * as echarts from 'echarts'

const props = defineProps({
  series: {
    type: Array,
    default: () => [],
  },
  mode: {
    type: String,
    default: 'bar',
  },
})

const chartEl = ref(null)
let chart = null

function buildOption() {
  const months = props.series[0]?.points?.map((point) => point.month) || []
  const isBar = props.mode === 'bar'

  return {
    backgroundColor: 'transparent',
    textStyle: {
      color: '#f5f4f1',
      fontFamily: 'Manrope, sans-serif',
    },
    tooltip: {
      trigger: 'axis',
      backgroundColor: '#17181b',
      borderColor: 'rgba(255,255,255,0.08)',
      textStyle: { color: '#f5f4f1' },
    },
    grid: {
      left: 8,
      right: 8,
      top: 18,
      bottom: 8,
      containLabel: true,
    },
    legend: {
      top: 0,
      textStyle: { color: '#9798a4' },
    },
    xAxis: {
      type: 'category',
      data: months,
      boundaryGap: isBar,
      axisLabel: { color: '#9798a4' },
      axisLine: { lineStyle: { color: 'rgba(255,255,255,0.1)' } },
      axisTick: { show: false },
    },
    yAxis: {
      type: 'value',
      axisLabel: { color: '#9798a4' },
      splitLine: { lineStyle: { color: 'rgba(255,255,255,0.06)' } },
    },
    series: props.series.map((entry, index) => ({
      name: entry.label,
      type: isBar ? 'bar' : 'line',
      smooth: !isBar,
      barMaxWidth: 22,
      symbol: isBar ? 'none' : 'circle',
      symbolSize: 8,
      itemStyle: {
        color: index === 0 ? '#ffd45f' : '#7ca6ff',
        borderRadius: isBar ? [8, 8, 0, 0] : 0,
      },
      lineStyle: {
        width: 3,
        color: index === 0 ? '#ffd45f' : '#7ca6ff',
      },
      areaStyle: !isBar && index === 0 ? { color: 'rgba(255,212,95,0.12)' } : undefined,
      data: entry.points.map((point) => Number(point.total || 0)),
    })),
  }
}

function renderChart() {
  if (!chartEl.value) {
    return
  }

  if (!chart) {
    chart = echarts.init(chartEl.value)
  }

  chart.setOption(buildOption())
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

watch(() => [props.series, props.mode], renderChart, { deep: true })
</script>

<template>
  <div ref="chartEl" class="analytics-chart"></div>
</template>
