<script setup>
import { RouterLink } from 'vue-router'

import IconGlyph from './IconGlyph.vue'

const items = [
  { name: 'expense', label: 'Expense', icon: 'ledger' },
  { name: 'summary', label: 'Summary', icon: 'summary' },
  { name: 'ai', label: 'AI', icon: 'sparkCircle' },
]
</script>

<template>
  <nav class="bottom-nav" aria-label="Primary">
    <RouterLink
      v-for="item in items"
      :key="item.name"
      :to="{ name: item.name }"
      class="bottom-nav__link"
    >
      <IconGlyph :name="item.icon" :size="18" />
      <span class="bottom-nav__label">{{ item.label }}</span>
    </RouterLink>
  </nav>
</template>
