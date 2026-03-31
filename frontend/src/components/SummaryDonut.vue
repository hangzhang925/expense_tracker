<template>
  <div class="chart-panel">
    <div ref="chartElement" class="chart-canvas" />
  </div>
</template>

<script setup>
import * as echarts from "echarts";
import { onBeforeUnmount, onMounted, ref, watch } from "vue";

const props = defineProps({
  items: {
    type: Array,
    default: () => []
  }
});

const chartElement = ref(null);
let chart;

function renderChart() {
  if (!chartElement.value) return;
  if (!chart) chart = echarts.init(chartElement.value);

  chart.setOption({
    tooltip: { trigger: "item" },
    series: [
      {
        type: "pie",
        radius: [ "58%", "84%" ],
        label: { show: false },
        data: props.items.map((item, index) => ({
          value: Number(item.total),
          name: item.name,
          itemStyle: {
            color: [ "#cf5f38", "#1f3b2c", "#d8a145", "#7f8d6c", "#5b4534" ][index % 5]
          }
        }))
      }
    ]
  });
}

onMounted(() => {
  renderChart();
  window.addEventListener("resize", renderChart);
});

watch(() => props.items, renderChart, { deep: true });

onBeforeUnmount(() => {
  window.removeEventListener("resize", renderChart);
  chart?.dispose();
});
</script>
