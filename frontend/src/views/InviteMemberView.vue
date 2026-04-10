<script setup>
import { computed, reactive, ref, watch } from 'vue'
import { useRouter } from 'vue-router'

import AppSelect from '../components/AppSelect.vue'
import AvatarBadge from '../components/AvatarBadge.vue'
import IconGlyph from '../components/IconGlyph.vue'
import { api } from '../services/api'
import { useAuthStore } from '../stores/auth'

const router = useRouter()
const auth = useAuthStore()

const ownerLedgers = computed(() => auth.ledgers.filter((ledger) => ledger.role === 'owner'))
const inviteForm = reactive({
  email: '',
  ledgerId: null,
})
const emailHint = ref('')
const emailState = ref('idle')
const submitMessage = ref('')
const submitError = ref('')
const isSaving = ref(false)
const matchedUser = ref(null)

let emailTimer = null

watch(
  ownerLedgers,
  (ledgers) => {
    if (!inviteForm.ledgerId && ledgers.length) {
      inviteForm.ledgerId = ledgers[0].id
    }
  },
  { immediate: true },
)

watch(
  () => inviteForm.email,
  (value) => {
    submitError.value = ''
    submitMessage.value = ''
    matchedUser.value = null
    emailState.value = 'idle'

    if (emailTimer) {
      clearTimeout(emailTimer)
    }

    const email = value.trim().toLowerCase()
    if (!email) {
      emailHint.value = 'Enter email'
      return
    }

    emailHint.value = 'Checking...'
    emailState.value = 'checking'
    emailTimer = setTimeout(async () => {
      try {
        const response = await api.lookupUserByEmail(email)
        matchedUser.value = response?.user || null
        emailHint.value = matchedUser.value?.name ? `Found ${matchedUser.value.name}` : 'Found user'
        emailState.value = 'valid'
      } catch {
        matchedUser.value = null
        emailHint.value = 'No account'
        emailState.value = 'invalid'
      }
    }, 250)
  },
)

async function submitInvite() {
  submitError.value = ''
  submitMessage.value = ''

  if (!inviteForm.email.trim() || !inviteForm.ledgerId) {
    submitError.value = 'Email and ledger required'
    return
  }

  if (emailState.value !== 'valid') {
    submitError.value = 'Use an existing user email'
    return
  }

  isSaving.value = true

  try {
    await api.addLedgerMember(inviteForm.ledgerId, { email: inviteForm.email.trim().toLowerCase() })
    await auth.refreshSession()
    submitMessage.value = 'Member added'
  } catch (error) {
    submitError.value = error instanceof Error ? error.message : 'Invite failed'
  } finally {
    isSaving.value = false
  }
}
</script>

<template>
  <div class="app-page app-page--detail">
    <header class="detail-topbar">
      <button class="topbar-icon" type="button" aria-label="Back" @click="router.back()">
        <IconGlyph name="back" :size="18" />
      </button>
      <h1>Invite</h1>
      <span></span>
    </header>

    <section class="profile-stack">
      <div class="detail-card detail-card--form">
        <label class="field">
          <span class="field__label">Email</span>
          <input v-model="inviteForm.email" class="input" type="email" placeholder="friend@example.com" />
          <span class="field__inline-hint" :class="`is-${emailState}`">{{ emailHint }}</span>
        </label>

        <div v-if="matchedUser" class="mini-user-row">
          <AvatarBadge :user="matchedUser" size="sm" />
          <strong>{{ matchedUser.name }}</strong>
        </div>

        <label class="field">
          <span class="field__label">Ledger</span>
          <AppSelect
            v-model="inviteForm.ledgerId"
            :options="ownerLedgers.map((ledger) => ({ label: ledger.name, value: ledger.id }))"
            placeholder="Pick a ledger"
          />
          <span class="field__inline-hint">Pick one</span>
        </label>

        <button class="primary-button" type="button" :disabled="isSaving || !ownerLedgers.length" @click="submitInvite">
          {{ isSaving ? 'Inviting...' : 'Invite member' }}
        </button>
        <p v-if="submitMessage" class="field__inline-feedback field__inline-feedback--ok">{{ submitMessage }}</p>
        <p v-if="submitError" class="field__inline-feedback field__inline-feedback--error">{{ submitError }}</p>
      </div>
    </section>
  </div>
</template>
