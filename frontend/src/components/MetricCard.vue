<template>
  <article class="metric-card">
    <div class="metric-card__icon">
      <slot name="icon" />
    </div>
    <div class="metric-card__body">
      <p class="metric-card__label">{{ label }}</p>
      <strong class="metric-card__value">{{ value }}</strong>
      <span v-if="meta" class="metric-card__meta">{{ meta }}</span>
    </div>
  </article>
</template>

<script setup>
defineProps({
  label: {
    type: String,
    required: true,
  },
  value: {
    type: String,
    required: true,
  },
  meta: {
    type: String,
    default: '',
  },
})
</script>
