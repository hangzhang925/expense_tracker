<script setup>
import { useRouter } from 'vue-router'

import AvatarBadge from '../components/AvatarBadge.vue'
import IconGlyph from '../components/IconGlyph.vue'
import { useAuthStore } from '../stores/auth'

const router = useRouter()
const auth = useAuthStore()

const settingItems = [
  { key: 'profile', label: 'Profile', route: { name: 'profile' } },
  { key: 'invite', label: 'Invite member to ledger', route: { name: 'invite-member' } },
]

async function signOut() {
  await auth.logout()
  router.replace({ name: 'login' })
}
</script>

<template>
  <div class="app-page app-page--detail">
    <header class="detail-topbar">
      <button class="topbar-icon" type="button" aria-label="Back" @click="router.back()">
        <IconGlyph name="back" :size="18" />
      </button>
      <h1>Settings</h1>
      <span></span>
    </header>

    <section class="settings-stack">
      <div class="settings-hero">
        <AvatarBadge :user="auth.user" size="xl" />
        <div>
          <h2>{{ auth.displayName }}</h2>
          <p>{{ auth.user?.email }}</p>
        </div>
      </div>

      <div class="settings-list">
        <button
          v-for="item in settingItems"
          :key="item.key"
          class="settings-row"
          type="button"
          @click="router.push(item.route)"
        >
          <span>{{ item.label }}</span>
          <IconGlyph name="chevronRight" :size="16" />
        </button>
      </div>

      <button class="danger-button settings-signout" type="button" @click="signOut">Sign out</button>
    </section>
  </div>
</template>
