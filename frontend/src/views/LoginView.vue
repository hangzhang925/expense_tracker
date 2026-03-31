<script setup>
import { reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'

import IconGlyph from '../components/IconGlyph.vue'
import { useAuthStore } from '../stores/auth'

const auth = useAuthStore()
const router = useRouter()
const route = useRoute()

const form = reactive({
  name: 'Hang',
  email: 'demo@example.com',
})

const message = ref('')

async function openDemoWorkspace() {
  message.value = ''
  await auth.loginDemo({
    name: form.name,
    email: form.email,
  })

  const redirect = typeof route.query.redirect === 'string' ? route.query.redirect : '/dashboard'
  router.push(redirect)
}
</script>

<template>
  <main class="auth-layout">
    <div class="auth-layout__card">
      <section class="hero-card">
        <p class="hero-card__eyebrow">Mobile-first finance capture</p>
        <h1 class="hero-card__title">Track spending without losing the flow.</h1>
        <p class="hero-card__subtitle">
          Expense Tracker MVP keeps the screen focused on fast entry, monthly summaries, and the one-handed motion of
          getting costs logged before the moment slips away.
        </p>

        <ul class="bullet-list">
          <li>Summary, combined list, and editor are all built as native PWA routes.</li>
          <li>Offline reads can fall back to cached summary and list data.</li>
          <li>Login is wired for Google Sign-In later, with a demo path for local development.</li>
        </ul>

        <div class="hero-card__actions">
          <button class="button" type="button" :disabled="auth.status === 'loading'" @click="openDemoWorkspace">
            <IconGlyph name="google" :size="18" />
            Open demo workspace
          </button>
          <RouterLink class="button-secondary" :to="{ name: 'summary' }">Preview shell</RouterLink>
        </div>
      </section>

      <section class="surface auth-layout__panel">
        <div class="login-brand">
          <div class="login-brand__mark">
            <IconGlyph name="receipt" :size="22" />
          </div>
          <div>
            <h2 class="login-brand__title">Expense Tracker</h2>
            <p class="login-brand__subtitle">Vue 3 + Vite PWA scaffold</p>
          </div>
        </div>

        <div class="login-grid">
          <div>
            <p>
              The real Google button will mount once `VITE_GOOGLE_CLIENT_ID` is available and the backend auth
              endpoint is active.
            </p>

            <div class="login-badges">
              <span class="status-pill"><span class="status-dot"></span> Cookie session ready</span>
              <span class="status-pill"><span class="status-dot"></span> PWA installable shell</span>
              <span class="status-pill"><span class="status-dot"></span> Offline read cache</span>
            </div>

            <div class="auth-note">
              Demo mode now uses the real backend auth route with a development token, so the login flow exercises
              <code>/auth/google</code>, <code>/auth/me</code>, and the same cookie session behavior as production.
            </div>
          </div>

          <form class="demo-form" @submit.prevent="openDemoWorkspace">
            <div class="demo-form__grid">
              <label class="field">
                <span class="field__label">Display name</span>
                <input v-model="form.name" class="input" type="text" name="display_name" autocomplete="name" />
              </label>

              <label class="field">
                <span class="field__label">Email</span>
                <input v-model="form.email" class="input" type="email" name="email" autocomplete="email" />
              </label>
            </div>

            <button class="button" type="submit" :disabled="auth.status === 'loading'">
              <IconGlyph name="spark" :size="18" />
              Enter workspace
            </button>

            <p v-if="message" class="field__hint">{{ message }}</p>
          </form>
        </div>
      </section>
    </div>
  </main>
</template>
