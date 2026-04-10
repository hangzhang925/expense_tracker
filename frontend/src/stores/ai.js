import { defineStore } from 'pinia'

import { api } from '../services/api'
import { useAuthStore } from './auth'

function normalizeThreadList(threads) {
  return [...threads].sort((left, right) => new Date(right.last_message_at || 0) - new Date(left.last_message_at || 0))
}

function isOpenWorkspaceThread(thread) {
  if (!thread || thread.status !== 'active') return false
  if (!thread.draft) return true
  return ['draft', 'ready'].includes(thread.draft.status)
}

export const useAiStore = defineStore('ai', {
  state: () => ({
    threads: [],
    activeThreadId: null,
    messages: [],
    draft: null,
    sessionNotice: null,
    status: 'idle',
    error: null,
    sending: false,
    bootstrappedForLedgerId: null,
  }),
  getters: {
    activeThread: (state) => state.threads.find((thread) => thread.id === state.activeThreadId) || null,
    activeThreads: (state) => state.threads.filter((thread) => isOpenWorkspaceThread(thread)),
    closedThreads: (state) => state.threads.filter((thread) => !isOpenWorkspaceThread(thread)),
    visibleMessages: (state) => state.messages.filter((message) => message.role !== 'tool'),
    activeDraftIsReady: (state) => state.draft?.status === 'ready',
  },
  actions: {
    reset() {
      this.threads = []
      this.activeThreadId = null
      this.messages = []
      this.draft = null
      this.sessionNotice = null
      this.status = 'idle'
      this.error = null
      this.sending = false
      this.bootstrappedForLedgerId = null
    },
    clearWorkspace() {
      this.activeThreadId = null
      this.messages = []
      this.draft = null
      this.sessionNotice = null
      this.error = null
    },
    async bootstrap() {
      const auth = useAuthStore()
      if (!auth.activeLedgerId) {
        this.reset()
        return
      }

      if (this.bootstrappedForLedgerId === auth.activeLedgerId && this.threads.length) {
        return
      }

      this.status = 'loading'
      this.error = null

      try {
        const threads = await api.listAiThreads(auth.activeLedgerId)
        this.threads = normalizeThreadList(threads)
        this.bootstrappedForLedgerId = auth.activeLedgerId
        this.clearWorkspace()
      } catch (error) {
        this.error = error instanceof Error ? error.message : 'Failed to load AI assistant'
      } finally {
        this.status = 'ready'
      }
    },
    async createThread(payload = {}) {
      const auth = useAuthStore()
      const response = await api.createAiThread(auth.activeLedgerId, payload)
      const thread = response?.ai_thread
      if (thread) {
        this.threads = normalizeThreadList([thread, ...this.threads.filter((entry) => entry.id !== thread.id)])
        this.activeThreadId = thread.id
        this.messages = response?.messages || []
        this.draft = response?.draft || null
        this.sessionNotice = null
      }
      return thread
    },
    async selectThread(threadId) {
      const auth = useAuthStore()
      if (!threadId) return

      this.status = 'loading'
      this.error = null

      try {
        const response = await api.getAiThread(auth.activeLedgerId, threadId)
        this.activeThreadId = response?.ai_thread?.id || threadId
        this.messages = response?.messages || []
        this.draft = response?.draft || null
        this.sessionNotice = null
        if (response?.ai_thread) {
          this.threads = normalizeThreadList([
            response.ai_thread,
            ...this.threads.filter((entry) => entry.id !== response.ai_thread.id),
          ])
        }
      } catch (error) {
        this.error = error instanceof Error ? error.message : 'Failed to load thread'
      } finally {
        this.status = 'ready'
      }
    },
    async openThreadFromQuery(threadId) {
      if (!threadId) return

      if (!this.threads.length) {
        await this.bootstrap()
      }

      if (Number(threadId) !== this.activeThreadId) {
        await this.selectThread(Number(threadId))
      }
    },
    async sendMessage(payload) {
      const auth = useAuthStore()
      if (!auth.activeLedgerId) return
      if (!this.activeThreadId || this.activeThread?.status === 'closed') await this.createThread()

      this.sending = true
      this.error = null

      try {
        const response = await api.sendAiMessage(auth.activeLedgerId, this.activeThreadId, payload)
        this.messages = response?.messages || []
        this.draft = response?.draft || null
        this.sessionNotice = null
        if (response?.ai_thread) {
          this.threads = normalizeThreadList([
            response.ai_thread,
            ...this.threads.filter((entry) => entry.id !== response.ai_thread.id),
          ])
        }
      } catch (error) {
        this.error = error instanceof Error ? error.message : 'Failed to send message'
        throw error
      } finally {
        this.sending = false
      }
    },
    async confirmDraft() {
      const auth = useAuthStore()
      if (!auth.activeLedgerId || !this.activeThreadId) return

      this.sending = true
      this.error = null

      try {
        const response = await api.confirmAiDraft(auth.activeLedgerId, this.activeThreadId)
        if (response?.ai_thread) {
          this.threads = normalizeThreadList([
            response.ai_thread,
            ...this.threads.filter((entry) => entry.id !== response.ai_thread.id),
          ])
        }
        this.sessionNotice = {
          kind: 'confirmed',
          message: 'Saved to your ledger. Start a fresh capture whenever you are ready.',
        }
        this.activeThreadId = null
        this.messages = []
        this.draft = null
      } catch (error) {
        this.error = error instanceof Error ? error.message : 'Failed to confirm draft'
        throw error
      } finally {
        this.sending = false
      }
    },
    async discardDraft() {
      const auth = useAuthStore()
      if (!auth.activeLedgerId || !this.activeThreadId) return

      this.sending = true
      this.error = null

      try {
        const response = await api.discardAiThread(auth.activeLedgerId, this.activeThreadId)
        if (response?.ai_thread) {
          this.threads = normalizeThreadList([
            response.ai_thread,
            ...this.threads.filter((entry) => entry.id !== response.ai_thread.id),
          ])
        }
        this.sessionNotice = {
          kind: 'discarded',
          message: 'Draft discarded. You are back to a clean session.',
        }
        this.activeThreadId = null
        this.messages = []
        this.draft = null
      } catch (error) {
        this.error = error instanceof Error ? error.message : 'Failed to discard draft'
        throw error
      } finally {
        this.sending = false
      }
    },
    async linkExpense(threadId, expenseItemId) {
      const auth = useAuthStore()
      if (!auth.activeLedgerId || !threadId || !expenseItemId) return

      const response = await api.linkAiDraftExpense(auth.activeLedgerId, threadId, expenseItemId)
      if (response?.ai_thread) {
        this.threads = normalizeThreadList([
          response.ai_thread,
          ...this.threads.filter((entry) => entry.id !== response.ai_thread.id),
        ])
      }
      this.sessionNotice = {
        kind: 'confirmed',
        message: 'Saved your edited expense. You can start another capture now.',
      }
      this.activeThreadId = null
      this.messages = []
      this.draft = null
    },
  },
})
