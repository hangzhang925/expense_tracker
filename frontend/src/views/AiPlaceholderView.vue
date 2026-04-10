<script setup>
import { computed, nextTick, onMounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'

import IconGlyph from '../components/IconGlyph.vue'
import { useAuthStore } from '../stores/auth'
import { useAiStore } from '../stores/ai'
import { formatCurrency, formatShortDate } from '../utils/format'

const auth = useAuthStore()
const ai = useAiStore()
const route = useRoute()
const router = useRouter()

const composer = reactive({
  content: '',
  files: [],
})
const fileInput = ref(null)
const messageList = ref(null)
const isComposingFresh = ref(false)

const activeThread = computed(() => ai.activeThread)
const activeDraft = computed(() => ai.draft)
const isViewingThread = computed(() => Boolean(ai.activeThreadId))
const canCompose = computed(() => isComposingFresh.value || (activeThread.value?.status === 'active'))
const threadList = computed(() => ai.threads)
const sessionStateLabel = computed(() => {
  if (!activeDraft.value) return 'New session'
  if (activeDraft.value.confirmed_expense_item_id) return 'Completed'
  if (activeDraft.value.status === 'deleted') return 'Discarded'
  return 'Draft'
})
const sessionTitle = computed(() => {
  if (activeDraft.value?.merchant_name) return activeDraft.value.merchant_name
  if (activeDraft.value?.confirmed_expense_item_id) return 'Saved expense'
  return 'Untitled expense'
})
const sessionMeta = computed(() => {
  if (!activeDraft.value) {
    return 'Start a new chat when you want to log something.'
  }

  const parts = []
  if (activeDraft.value.amount) parts.push(formatCurrency(activeDraft.value.amount))
  if (activeDraft.value.expense_date) parts.push(formatShortDate(activeDraft.value.expense_date))
  if (activeDraft.value.category?.name) parts.push(activeDraft.value.category.name)
  return parts.join(' · ') || 'Still collecting details'
})

function threadStatus(thread) {
  return thread?.draft?.confirmed_expense_item_id ? 'completed' : 'draft'
}

function threadStatusLabel(thread) {
  return threadStatus(thread) === 'completed' ? 'Completed' : 'Draft'
}

function threadTitle(thread) {
  return thread?.draft?.merchant_name || thread?.title || 'Untitled expense'
}

function threadSubtitle(thread) {
  const draft = thread?.draft
  if (!draft) return thread?.last_message_preview || 'No details yet'

  const parts = []
  if (draft.amount) parts.push(formatCurrency(draft.amount))
  if (draft.expense_date) parts.push(formatShortDate(draft.expense_date))
  if (draft.category?.name) parts.push(draft.category.name)
  return parts.join(' · ') || thread?.last_message_preview || 'No details yet'
}

function resetComposer() {
  composer.content = ''
  composer.files = []
  if (fileInput.value) fileInput.value.value = ''
}

function syncFiles(event) {
  composer.files = Array.from(event.target.files || [])
}

async function focusComposer() {
  await nextTick()
  const textarea = document.getElementById('ai-message')
  textarea?.focus()
}

async function openFreshSession() {
  ai.clearWorkspace()
  isComposingFresh.value = true
  const query = { ...route.query }
  delete query.threadId
  await router.replace({ name: 'ai', query })
  await focusComposer()
}

async function selectThread(threadId) {
  isComposingFresh.value = false
  await ai.selectThread(threadId)
}

function openReceiptPicker() {
  if (!canCompose.value) {
    openFreshSession()
    return
  }
  fileInput.value?.click()
}

async function sendMessage() {
  const content = String(composer.content || '').trim()
  if (!content && !composer.files.length) return

  if (!canCompose.value) {
    isComposingFresh.value = true
  }

  await ai.sendMessage({
    content,
    attachments: composer.files,
  })

  isComposingFresh.value = false
  resetComposer()
}

async function confirmDraft() {
  await ai.confirmDraft()
  isComposingFresh.value = false
}

async function discardDraft() {
  await ai.discardDraft()
  isComposingFresh.value = false
}

function editDraft() {
  if (!ai.activeThreadId) return
  router.push({ name: 'editor', query: { kind: 'item', ai_thread_id: ai.activeThreadId } })
}

function openSavedExpense() {
  if (!activeDraft.value?.confirmed_expense_item_id) return
  router.push({
    name: 'expense-detail',
    params: { recordType: 'item', id: activeDraft.value.confirmed_expense_item_id },
  })
}

async function scrollToBottom() {
  await nextTick()
  const element = messageList.value
  if (element) element.scrollTop = element.scrollHeight
}

watch(() => ai.messages.length, scrollToBottom)
watch(() => auth.activeLedgerId, async () => {
  await ai.bootstrap()
})
watch(() => route.query.threadId, async (value) => {
  if (!value) return
  isComposingFresh.value = false
  await ai.openThreadFromQuery(Number(value))
})

onMounted(async () => {
  await ai.bootstrap()
  if (route.query.threadId) {
    await ai.openThreadFromQuery(Number(route.query.threadId))
  }
  await scrollToBottom()
})
</script>

<template>
  <div class="ai-page">
    <header class="mobile-topbar">
      <h1 class="ai-page__title">AI</h1>
      <span class="ai-page__caption">Expense capture</span>
    </header>

    <button class="ai-entry" type="button" @click="openFreshSession">
      <div class="ai-entry__copy">
        <span class="sheet-label">New session</span>
        <strong>Chat with AI</strong>
        <p>Start a clean expense capture. A session is only created after you send a message.</p>
      </div>
      <span class="ai-entry__icon">
        <IconGlyph name="spark" :size="18" />
      </span>
    </button>

    <section v-if="isViewingThread || isComposingFresh" class="ai-session">
      <div class="ai-session__header">
        <div>
          <p class="sheet-label">{{ sessionStateLabel }}</p>
          <h2>{{ sessionTitle }}</h2>
          <p>{{ sessionMeta }}</p>
        </div>
        <button
          v-if="isViewingThread"
          class="ai-session__close"
          type="button"
          aria-label="Close session"
          @click="ai.clearWorkspace()"
        >
          <IconGlyph name="close" :size="16" />
        </button>
      </div>

      <section v-if="activeDraft" class="ai-detail-card">
        <div class="ai-detail-card__header">
          <span class="ai-detail-card__badge" :class="`is-${sessionStateLabel.toLowerCase()}`">{{ sessionStateLabel }}</span>
        </div>

        <div class="ai-detail-grid">
          <div>
            <span>Merchant</span>
            <strong>{{ activeDraft.merchant_name || 'Missing' }}</strong>
          </div>
          <div>
            <span>Amount</span>
            <strong>{{ activeDraft.amount ? formatCurrency(activeDraft.amount) : 'Missing' }}</strong>
          </div>
          <div>
            <span>Date</span>
            <strong>{{ activeDraft.expense_date ? formatShortDate(activeDraft.expense_date) : 'Missing' }}</strong>
          </div>
          <div>
            <span>Category</span>
            <strong>{{ activeDraft.category?.name || 'Missing' }}</strong>
          </div>
          <div>
            <span>Receipt</span>
            <strong>{{ activeDraft.has_receipt ? 'Attached' : activeDraft.has_receipt === false ? 'No receipt' : 'Unknown' }}</strong>
          </div>
          <div>
            <span>Collection</span>
            <strong>{{ activeDraft.collection?.name || 'None' }}</strong>
          </div>
        </div>

        <div class="ai-detail-card__actions">
          <template v-if="activeDraft.confirmed_expense_item_id">
            <button class="text-button text-button--muted" type="button" @click="openSavedExpense">Open item</button>
          </template>
          <template v-else-if="activeThread?.status === 'active'">
            <div class="ai-detail-card__actions-left">
              <button class="text-button text-button--muted" type="button" @click="discardDraft">Discard</button>
              <button class="text-button text-button--muted" type="button" @click="editDraft">Edit</button>
            </div>
            <button
              class="primary-button primary-button--compact"
              type="button"
              :disabled="ai.sending || activeDraft.status !== 'ready'"
              @click="confirmDraft"
            >
              Save expense
            </button>
          </template>
        </div>
      </section>

      <section v-if="isViewingThread" ref="messageList" class="ai-message-list">
        <article
          v-for="message in ai.visibleMessages"
          :key="message.id"
          class="ai-bubble"
          :class="`ai-bubble--${message.role}`"
        >
          <div class="ai-bubble__meta">{{ message.role === 'assistant' ? 'AI' : 'You' }}</div>
          <p v-if="message.content">{{ message.content }}</p>
        </article>
      </section>

      <form v-if="canCompose" class="ai-composer" @submit.prevent="sendMessage">
        <input ref="fileInput" class="is-hidden" name="receipt" type="file" accept="image/png,image/jpeg,image/webp,image/heic" @change="syncFiles" />

        <div class="ai-composer__field">
          <textarea
            v-model="composer.content"
            id="ai-message"
            name="ai-message"
            class="ai-composer__input"
            placeholder="Try: 今天去 Costco 花了 50"
            rows="1"
          />
          <button class="ai-composer__icon" type="button" aria-label="Upload receipt" @click="openReceiptPicker">
            <IconGlyph name="receipt" :size="16" />
          </button>
        </div>

        <div v-if="composer.files.length" class="ai-upload-list">
          <span v-for="file in composer.files" :key="file.name" class="ai-upload-chip">{{ file.name }}</span>
        </div>

        <button class="primary-button" type="submit" :disabled="ai.sending">
          {{ ai.sending ? 'Thinking...' : 'Send' }}
        </button>
      </form>
    </section>

    <section v-if="ai.error" class="ai-error-card">
      <p class="sheet-label">AI error</p>
      <p>{{ ai.error }}</p>
    </section>

    <section class="ai-history">
      <div class="ai-history__header">
        <h2>Past conversations</h2>
        <span>{{ threadList.length }}</span>
      </div>

      <div class="ai-history__list">
        <button
          v-for="thread in threadList"
          :key="thread.id"
          class="ai-history-item"
          :class="{ 'is-active': thread.id === ai.activeThreadId }"
          type="button"
          @click="selectThread(thread.id)"
        >
          <span class="ai-history-item__icon" :class="`is-${threadStatus(thread)}`">
            <IconGlyph :name="threadStatus(thread)" :size="16" />
          </span>

          <div class="ai-history-item__copy">
            <div class="ai-history-item__topline">
              <strong>{{ threadTitle(thread) }}</strong>
              <span>{{ threadStatusLabel(thread) }}</span>
            </div>
            <p>{{ threadSubtitle(thread) }}</p>
          </div>
        </button>
      </div>
    </section>
  </div>
</template>

<style scoped>
.ai-page {
  min-height: 100%;
  display: grid;
  gap: 14px;
  padding:
    max(12px, env(safe-area-inset-top))
    14px
    calc(var(--tabbar-bottom-safe) + 20px);
  background: linear-gradient(180deg, #111214 0%, #090a0d 100%);
}

.ai-page__title {
  margin: 0;
  font-size: 1.1rem;
}

.ai-page__caption {
  color: rgba(255, 255, 255, 0.54);
  font-size: 0.78rem;
}

.ai-entry,
.ai-session,
.ai-error-card,
.ai-detail-card,
.ai-history-item,
.ai-bubble,
.ai-composer {
  border-radius: 24px;
  border: 1px solid rgba(255, 255, 255, 0.06);
  background: rgba(24, 25, 29, 0.96);
  color: #f7f4ef;
}

.ai-entry {
  padding: 16px;
  display: flex;
  justify-content: space-between;
  gap: 16px;
  text-align: left;
  background:
    radial-gradient(circle at top right, rgba(255, 208, 103, 0.1), transparent 35%),
    rgba(24, 25, 29, 0.98);
}

.ai-entry__copy {
  display: grid;
  gap: 4px;
}

.ai-entry__copy strong {
  font-size: 1.2rem;
}

.ai-entry__copy p {
  margin: 0;
  color: rgba(255, 255, 255, 0.62);
  line-height: 1.5;
}

.ai-entry__icon,
.ai-session__close {
  width: 42px;
  height: 42px;
  border-radius: 50%;
  display: grid;
  place-items: center;
  background: rgba(255, 255, 255, 0.05);
  color: inherit;
  border: 0;
}

.ai-session {
  padding: 14px;
  display: grid;
  gap: 12px;
}

.ai-session__header {
  display: flex;
  justify-content: space-between;
  gap: 12px;
}

.ai-session__header h2 {
  margin: 4px 0 0;
  font-size: 1.05rem;
}

.ai-session__header p {
  margin: 6px 0 0;
  color: rgba(255, 255, 255, 0.6);
  line-height: 1.45;
}

.ai-detail-card {
  padding: 14px;
  display: grid;
  gap: 12px;
  background: rgba(255, 255, 255, 0.02);
}

.ai-detail-card__header {
  display: flex;
  justify-content: flex-end;
}

.ai-detail-card__badge {
  min-height: 28px;
  padding: 4px 10px;
  border-radius: 999px;
  font-size: 0.72rem;
  font-weight: 800;
}

.ai-detail-card__badge.is-completed {
  background: rgba(98, 214, 151, 0.14);
  color: #7ce6aa;
}

.ai-detail-card__badge.is-draft {
  background: rgba(255, 208, 103, 0.12);
  color: #ffd76f;
}

.ai-detail-grid {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 12px;
}

.ai-detail-grid span {
  color: rgba(255, 255, 255, 0.56);
  font-size: 0.72rem;
}

.ai-detail-grid strong {
  display: block;
  margin-top: 4px;
  font-size: 0.92rem;
}

.ai-detail-card__actions {
  display: flex;
  justify-content: space-between;
  gap: 10px;
}

.ai-detail-card__actions-left {
  display: flex;
  gap: 8px;
  flex-wrap: wrap;
}

.ai-message-list {
  display: grid;
  gap: 10px;
  max-height: 320px;
  overflow-y: auto;
  padding-right: 2px;
}

.ai-bubble {
  padding: 12px 14px;
}

.ai-bubble--assistant {
  margin-right: 28px;
  background: rgba(255, 255, 255, 0.04);
}

.ai-bubble--user {
  margin-left: 28px;
  background: rgba(255, 208, 103, 0.12);
}

.ai-bubble__meta {
  margin-bottom: 8px;
  color: rgba(255, 255, 255, 0.54);
  font-size: 0.68rem;
  text-transform: uppercase;
  letter-spacing: 0.06em;
}

.ai-bubble p {
  margin: 0;
  line-height: 1.5;
}

.ai-composer {
  padding: 12px;
  display: grid;
  gap: 10px;
}

.ai-composer__field {
  display: grid;
  grid-template-columns: minmax(0, 1fr) auto;
  gap: 10px;
  align-items: end;
}

.ai-composer__input {
  width: 100%;
  min-height: 52px;
  max-height: 140px;
  resize: none;
  border: 1px solid rgba(255, 255, 255, 0.08);
  border-radius: 18px;
  background: rgba(255, 255, 255, 0.04);
  color: inherit;
  padding: 14px 16px;
}

.ai-composer__icon {
  width: 44px;
  height: 44px;
  border: 0;
  border-radius: 50%;
  display: grid;
  place-items: center;
  background: rgba(255, 255, 255, 0.06);
  color: inherit;
}

.ai-upload-list {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.ai-upload-chip {
  min-height: 32px;
  padding: 0 12px;
  border-radius: 999px;
  display: inline-flex;
  align-items: center;
  background: rgba(255, 255, 255, 0.06);
  font-size: 0.76rem;
}

.ai-history {
  display: grid;
  gap: 10px;
}

.ai-error-card {
  padding: 14px 16px;
  display: grid;
  gap: 8px;
  border-color: rgba(255, 124, 124, 0.22);
  background: rgba(78, 24, 24, 0.34);
}

.ai-error-card p {
  margin: 0;
  line-height: 1.5;
}

.ai-history__header {
  display: flex;
  justify-content: space-between;
  align-items: baseline;
  gap: 10px;
}

.ai-history__header h2 {
  margin: 0;
  font-size: 0.95rem;
}

.ai-history__header span {
  color: rgba(255, 255, 255, 0.54);
  font-size: 0.76rem;
}

.ai-history__list {
  display: grid;
  gap: 10px;
}

.ai-history-item {
  padding: 14px;
  display: grid;
  grid-template-columns: auto minmax(0, 1fr);
  gap: 12px;
  text-align: left;
}

.ai-history-item.is-active {
  border-color: rgba(255, 208, 103, 0.22);
  background:
    radial-gradient(circle at top right, rgba(255, 208, 103, 0.06), transparent 40%),
    rgba(24, 25, 29, 0.98);
}

.ai-history-item__icon {
  width: 34px;
  height: 34px;
  border-radius: 12px;
  display: grid;
  place-items: center;
  background: rgba(255, 255, 255, 0.05);
}

.ai-history-item__icon.is-completed {
  color: #7ce6aa;
}

.ai-history-item__icon.is-draft {
  color: #ffd76f;
}

.ai-history-item__copy {
  min-width: 0;
}

.ai-history-item__topline {
  display: flex;
  justify-content: space-between;
  gap: 8px;
}

.ai-history-item__topline strong,
.ai-history-item__topline span,
.ai-history-item__copy p {
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}

.ai-history-item__topline span {
  color: rgba(255, 255, 255, 0.56);
  font-size: 0.74rem;
}

.ai-history-item__copy p {
  margin: 6px 0 0;
  color: rgba(255, 255, 255, 0.6);
  font-size: 0.78rem;
}

@media (max-width: 380px) {
  .ai-detail-grid {
    grid-template-columns: 1fr;
  }

  .ai-bubble--assistant,
  .ai-bubble--user {
    margin-inline: 0;
  }

  .ai-detail-card__actions {
    flex-direction: column;
  }

  .ai-detail-card__actions-left {
    width: 100%;
  }
}
</style>
