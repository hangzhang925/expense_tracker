<script setup>
import { computed, onBeforeUnmount, ref } from 'vue'
import { useRouter } from 'vue-router'

import AvatarCropDialog from '../components/AvatarCropDialog.vue'
import AvatarBadge from '../components/AvatarBadge.vue'
import IconGlyph from '../components/IconGlyph.vue'
import { useAuthStore } from '../stores/auth'
import { createCroppedAvatarFile, loadImageFromUrl } from '../utils/avatarCrop'

const router = useRouter()
const auth = useAuthStore()

const draftName = ref(auth.displayName)
const statusMessage = ref('')
const errorMessage = ref('')
const avatarFile = ref(null)
const avatarPreview = ref('')
const avatarSourcePreview = ref('')
const avatarSourceFileName = ref('')
const avatarImageSize = ref({ width: 0, height: 0 })
const showAvatarCropDialog = ref(false)
const isSaving = ref(false)

const nameLength = computed(() => draftName.value.trim().length)
const avatarFileLabel = computed(() => avatarFile.value?.name || 'Choose photo')

function revokeBlobUrl(url) {
  if (url?.startsWith('blob:')) {
    URL.revokeObjectURL(url)
  }
}

async function onAvatarChange(event) {
  const file = event.target.files?.[0]
  event.target.value = ''

  if (!file) {
    return
  }

  errorMessage.value = ''
  statusMessage.value = ''

  const sourceUrl = URL.createObjectURL(file)

  try {
    const image = await loadImageFromUrl(sourceUrl)
    revokeBlobUrl(avatarSourcePreview.value)
    avatarSourcePreview.value = sourceUrl
    avatarSourceFileName.value = file.name
    avatarImageSize.value = {
      width: image.naturalWidth,
      height: image.naturalHeight,
    }
    showAvatarCropDialog.value = true
  } catch (error) {
    revokeBlobUrl(sourceUrl)
    errorMessage.value = error instanceof Error ? error.message : 'Unable to open selected image'
  }
}

function cancelAvatarCrop() {
  revokeBlobUrl(avatarSourcePreview.value)
  avatarSourcePreview.value = ''
  avatarSourceFileName.value = ''
  avatarImageSize.value = { width: 0, height: 0 }
  showAvatarCropDialog.value = false
}

async function applyAvatarCrop(crop) {
  try {
    const nextAvatarFile = await createCroppedAvatarFile({
      sourceUrl: avatarSourcePreview.value,
      fileName: avatarSourceFileName.value || 'avatar.png',
      crop,
    })

    revokeBlobUrl(avatarPreview.value)
    avatarFile.value = nextAvatarFile
    avatarPreview.value = URL.createObjectURL(nextAvatarFile)
    cancelAvatarCrop()
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Unable to prepare avatar'
  }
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
    revokeBlobUrl(avatarPreview.value)
    avatarPreview.value = ''
    statusMessage.value = 'Profile updated.'
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Unable to update profile'
  } finally {
    isSaving.value = false
  }
}

onBeforeUnmount(() => {
  revokeBlobUrl(avatarPreview.value)
  revokeBlobUrl(avatarSourcePreview.value)
})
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

    <AvatarCropDialog
      v-if="showAvatarCropDialog && avatarSourcePreview"
      :image-url="avatarSourcePreview"
      :image-width="avatarImageSize.width"
      :image-height="avatarImageSize.height"
      :file-name="avatarSourceFileName"
      @cancel="cancelAvatarCrop"
      @confirm="applyAvatarCrop"
    />
  </div>
</template>
