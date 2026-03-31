<script setup>
import { computed } from 'vue'
import { useRouter } from 'vue-router'

import IconGlyph from './IconGlyph.vue'
import { useAuthStore } from '../stores/auth'

const auth = useAuthStore()
const router = useRouter()

const initials = computed(() => {
  const label = auth.user?.name || auth.user?.email || 'U'
  return label
    .split(' ')
    .map((part) => part.charAt(0))
    .join('')
    .slice(0, 2)
    .toUpperCase()
})

async function signOut() {
  await auth.logout()
  router.push({ name: 'login' })
}
</script>

<template>
  <header class="topbar">
    <div class="topbar__brand">
      <div class="topbar__mark">
        <IconGlyph name="receipt" :size="18" />
      </div>
      <div>
        <p class="topbar__eyebrow">Expense Tracker</p>
        <h1 class="topbar__title">MVP workspace</h1>
      </div>
    </div>

    <div class="topbar__actions">
      <div class="user-chip">
        <div class="user-chip__avatar">{{ initials }}</div>
        <div class="user-chip__text">
          <strong>{{ auth.displayName }}</strong>
          <span v-if="auth.user?.email">{{ auth.user.email }}</span>
        </div>
      </div>

      <button class="icon-button" type="button" @click="signOut">
        <IconGlyph name="logout" :size="18" />
      </button>
    </div>
  </header>
</template>
