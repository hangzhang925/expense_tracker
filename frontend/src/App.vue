<script setup>
import { computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'

import BottomNav from './components/BottomNav.vue'
import IconGlyph from './components/IconGlyph.vue'

const route = useRoute()
const router = useRouter()

const showAppChrome = computed(() => route.name && route.name !== 'login')
const showBottomNav = computed(() => route.meta.chrome === 'root' || route.meta.chrome === 'detail')
const showCreateButton = computed(() => route.meta.chrome === 'root' && route.name !== 'ai')

function openEditor() {
  router.push({ name: 'editor' })
}
</script>

<template>
  <div class="mobile-app-shell">
    <div class="mobile-app-shell__content" :class="{ 'mobile-app-shell__content--with-nav': showBottomNav }">
      <RouterView />
    </div>

    <template v-if="showAppChrome">
      <button v-if="showCreateButton" class="floating-create-button" type="button" aria-label="Create expense" @click="openEditor">
        <IconGlyph name="plus" :size="24" />
      </button>

      <BottomNav v-if="showBottomNav" />
    </template>
  </div>
</template>
