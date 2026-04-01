<script setup>
import { computed, nextTick, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'

import IconGlyph from '../components/IconGlyph.vue'
import { decodeGoogleIdToken, renderGoogleSignInButton } from '../services/googleAuth'
import { useAuthStore } from '../stores/auth'

const auth = useAuthStore()
const router = useRouter()
const route = useRoute()
const googleButton = ref(null)
const googleSdkReady = ref(false)
const googleSdkError = ref('')

const loginHint = computed(() => {
  if (auth.status === 'loading') {
    return 'Waiting for Google to finish authentication...'
  }

  if (googleSdkError.value) {
    return googleSdkError.value
  }

  if (auth.error && auth.error !== 'Authentication required') {
    return auth.error
  }

  return 'Use the Google account you already authorized for this app.'
})

function redirectToWorkspace() {
  const redirect = typeof route.query.redirect === 'string' ? route.query.redirect : '/dashboard'
  router.push(redirect)
}

async function handleGoogleCredential(response) {
  try {
    const profile = decodeGoogleIdToken(response.credential)

    await auth.loginWithGoogle({
      idToken: profile.idToken,
      identifier: profile.identifier,
      email: profile.email,
      name: profile.name,
      avatarUrl: profile.avatarUrl,
    })

    redirectToWorkspace()
  } catch (error) {
    auth.error = error instanceof Error ? error.message : 'Google sign-in failed'
  }
}

async function setupGoogleButton() {
  if (!googleButton.value) {
    return
  }

  googleSdkError.value = ''

  try {
    await renderGoogleSignInButton(googleButton.value, handleGoogleCredential)
    googleSdkReady.value = true
  } catch (error) {
    googleSdkReady.value = false
    googleSdkError.value = error instanceof Error ? error.message : 'Unable to load Google Sign-In'
  }
}

onMounted(async () => {
  await nextTick()
  await setupGoogleButton()
})

watch(
  () => route.fullPath,
  async () => {
    await nextTick()
    await setupGoogleButton()
  },
)
</script>

<template>
  <main class="auth-layout auth-layout--minimal">
    <section class="surface private-login-card">
      <div class="login-brand login-brand--centered">
        <div class="login-brand__mark">
          <IconGlyph name="receipt" :size="22" />
        </div>
        <div>
          <h1 class="login-brand__title">Expense Tracker</h1>
          <p class="login-brand__subtitle">Private expense dashboard</p>
        </div>
      </div>

      <div class="private-login-card__button-wrap">
        <div v-if="!googleSdkReady" class="private-login-card__button private-login-card__button--placeholder">
          <IconGlyph name="google" :size="18" />
          <span>{{ auth.status === 'loading' ? 'Signing in...' : 'Loading Google Sign-In...' }}</span>
        </div>

        <div ref="googleButton" class="private-login-card__google-button" :class="{ 'is-hidden': !googleSdkReady }" />
      </div>

      <p class="auth-note" :class="{ 'auth-note--error': Boolean(googleSdkError || (auth.error && auth.error !== 'Authentication required')) }">
        {{ loginHint }}
      </p>
    </section>
  </main>
</template>
