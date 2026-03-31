<script setup>
import { RouterLink } from 'vue-router'

import IconGlyph from './IconGlyph.vue'

const items = [
  { name: 'summary', label: 'Summary', icon: 'dashboard' },
  { name: 'combined', label: 'List', icon: 'list' },
  { name: 'editor', label: 'Editor', icon: 'editor' },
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
      <span>{{ item.label }}</span>
    </RouterLink>
  </nav>
</template>
