<script setup>
import { computed, ref } from 'vue'
import { useRouter } from 'vue-router'

import AvatarBadge from '../components/AvatarBadge.vue'
import IconGlyph from '../components/IconGlyph.vue'
import { useAuthStore } from '../stores/auth'

const router = useRouter()
const auth = useAuthStore()

const draftName = ref(auth.displayName)
const statusMessage = ref('')
const errorMessage = ref('')
const avatarFile = ref(null)
const avatarPreview = ref('')
const isSaving = ref(false)

const nameLength = computed(() => draftName.value.trim().length)
const avatarFileLabel = computed(() => avatarFile.value?.name || 'Choose photo')

function onAvatarChange(event) {
  const file = event.target.files?.[0]
  avatarFile.value = file || null
  avatarPreview.value = file ? URL.createObjectURL(file) : ''
}

async function saveProfile() {
  isSaving.value = true
  statusMessage.value = ''
  errorMessage.value = ''

  try {
    await auth.updateProfile({
      name: draftName.value.trim(),
      avatar: avatarFile.value,
    })
    draftName.value = auth.displayName
    avatarFile.value = null
    avatarPreview.value = ''
    statusMessage.value = 'Profile updated.'
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Unable to update profile'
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
      <h1>Profile</h1>
      <span></span>
    </header>

    <section class="profile-stack">
      <div class="profile-hero">
        <div class="profile-avatar-wrap">
          <AvatarBadge :user="{ ...auth.user, avatar_url: avatarPreview || auth.user?.avatar_url }" size="xl" />
        </div>
        <div>
          <h2>{{ auth.displayName }}</h2>
          <p>{{ auth.user?.email }}</p>
        </div>
      </div>

      <div class="detail-card">
        <p class="sheet-label">Profile</p>
        <label class="field">
          <span class="field__label">Avatar</span>
          <label class="upload-field">
            <input class="upload-field__input" type="file" accept="image/*" @change="onAvatarChange" />
            <span class="upload-field__button">Upload</span>
            <span class="upload-field__name">{{ avatarFileLabel }}</span>
          </label>
          <span class="field__inline-hint">Square works best</span>
        </label>

        <label class="field">
          <span class="field__label">Display name</span>
          <input v-model="draftName" class="input" type="text" maxlength="18" placeholder="Your name" />
          <span class="field__inline-hint">{{ nameLength }}/18</span>
        </label>
        <button class="primary-button" type="button" :disabled="isSaving" @click="saveProfile">{{ isSaving ? 'Saving...' : 'Save changes' }}</button>
        <p v-if="statusMessage" class="field__inline-feedback field__inline-feedback--ok">{{ statusMessage }}</p>
        <p v-if="errorMessage" class="field__inline-feedback field__inline-feedback--error">{{ errorMessage }}</p>
      </div>

      <div class="detail-card">
        <p class="sheet-label">Account</p>
        <div class="detail-row">
          <span>Current ledger</span>
          <strong>{{ auth.activeLedger?.name || 'None selected' }}</strong>
        </div>
        <div class="detail-row">
          <span>Signed in as</span>
          <strong>{{ auth.user?.email || 'Guest' }}</strong>
        </div>
      </div>
    </section>
  </div>
</template>
