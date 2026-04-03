<script setup>
import { computed } from 'vue'

const props = defineProps({
  user: {
    type: Object,
    default: null,
  },
  size: {
    type: String,
    default: 'md',
  },
})

const fallback = computed(() => {
  const label = String(props.user?.name || props.user?.email || '?').trim()
  if (!label) {
    return '?'
  }

  if (/[\u3400-\u9fff]/.test(label)) {
    return label.charAt(0)
  }

  const parts = label.split(/\s+/).filter(Boolean)
  if (parts.length > 1) {
    return parts
      .slice(0, 2)
      .map((part) => part.charAt(0))
      .join('')
      .toUpperCase()
  }

  return label.slice(0, 2).toUpperCase()
})
</script>

<template>
  <span class="avatar-badge" :class="`avatar-badge--${size}`">
    <img v-if="user?.avatar_url" :src="user.avatar_url" :alt="user?.name || 'Avatar'" />
    <span v-else>{{ fallback }}</span>
  </span>
</template>
