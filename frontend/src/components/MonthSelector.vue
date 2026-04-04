<script setup>
import { computed } from 'vue'

import IconGlyph from './IconGlyph.vue'
import { formatMonthLabel, monthKeyFromDate, shiftMonth } from '../utils/format'

const props = defineProps({
  modelValue: {
    type: String,
    required: true,
  },
  title: {
    type: String,
    default: '',
  },
  subtitle: {
    type: String,
    default: '',
  },
})

const emit = defineEmits(['update:modelValue'])

const isCurrentMonth = computed(() => props.modelValue === monthKeyFromDate())
const label = computed(() => formatMonthLabel(props.modelValue))

function move(delta) {
  emit('update:modelValue', shiftMonth(props.modelValue, delta))
}

function resetToCurrent() {
  emit('update:modelValue', monthKeyFromDate())
}
</script>

<template>
  <div class="month-selector">
    <div class="month-selector__copy">
      <p v-if="title" class="sheet-label">{{ title }}</p>
      <strong>{{ label }}</strong>
      <p v-if="subtitle">{{ subtitle }}</p>
    </div>

    <div class="month-selector__actions">
      <button class="topbar-icon topbar-icon--small" type="button" aria-label="Previous month" @click="move(-1)">
        <IconGlyph name="chevronLeft" :size="16" />
      </button>
      <button class="topbar-icon topbar-icon--small" type="button" aria-label="Next month" @click="move(1)">
        <IconGlyph name="chevronRight" :size="16" />
      </button>
      <button class="mini-chip" type="button" :disabled="isCurrentMonth" @click="resetToCurrent">Current</button>
    </div>
  </div>
</template>
