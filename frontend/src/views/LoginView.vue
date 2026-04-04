<script setup>
import { computed, nextTick, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'

import { decodeGoogleIdToken, renderGoogleSignInButton } from '../services/googleAuth'
import { useAuthStore } from '../stores/auth'

const auth = useAuthStore()
const router = useRouter()
const googleButton = ref(null)
const googleSdkReady = ref(false)
const googleSdkError = ref('')
const isDevLoginEnabled = import.meta.env.VITE_ENABLE_DEV_LOGIN === 'true'
const DEV_DEMO_ACCOUNT = {
  email: 'dev-local@example.com',
  name: 'Dev Local',
}

const loginError = computed(() => {
  if (googleSdkError.value) {
    return googleSdkError.value
  }

  if (auth.error && auth.error !== 'Authentication required') {
    return auth.error
  }

  return ''
})

function redirectToWorkspace() {
  router.push({ name: 'expense' })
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

async function handleDevLogin() {
  try {
    await auth.loginDemo(DEV_DEMO_ACCOUNT)
    redirectToWorkspace()
  } catch (error) {
    auth.error = error instanceof Error ? error.message : 'Demo sign-in failed'
  }
}

onMounted(async () => {
  await nextTick()
  await setupGoogleButton()
})
</script>

<template>
  <main class="auth-layout auth-layout--logo">
    <section class="surface private-login-card private-login-card--logo">
      <img class="private-login-card__logo" src="/wallet-logo.png" alt="Wallet logo" />

      <div class="private-login-card__button-wrap private-login-card__button-wrap--logo">
        <div v-if="!googleSdkReady" class="private-login-card__button private-login-card__button--placeholder">
          <span>{{ auth.status === 'loading' ? 'Signing in...' : 'Loading Google login...' }}</span>
        </div>

        <div ref="googleButton" class="private-login-card__google-button" :class="{ 'is-hidden': !googleSdkReady }" />

        <button
          v-if="isDevLoginEnabled"
          type="button"
          class="private-login-card__dev-button"
          :disabled="auth.status === 'loading'"
          @click="handleDevLogin"
        >
          Continue with local dev account
        </button>
      </div>

      <p v-if="isDevLoginEnabled" class="private-login-card__dev-note">
        Uses the isolated <code>dev-local@example.com</code> account so local testing stays separate from real user data.
      </p>

      <p v-if="loginError" class="auth-note auth-note--error">{{ loginError }}</p>
    </section>
  </main>
</template>
