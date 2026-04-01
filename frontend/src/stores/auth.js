import { defineStore } from 'pinia'

import { api } from '../services/api'

function getStoredActiveLedgerId() {
  if (typeof window === 'undefined') {
    return null
  }

  return window.localStorage.getItem('expense_tracker_active_ledger_id')
}

function setStoredActiveLedgerId(ledgerId) {
  if (typeof window === 'undefined') {
    return
  }

  if (ledgerId) {
    window.localStorage.setItem('expense_tracker_active_ledger_id', String(ledgerId))
  } else {
    window.localStorage.removeItem('expense_tracker_active_ledger_id')
  }
}

export const useAuthStore = defineStore('auth', {
  state: () => ({
    user: null,
    ledgers: [],
    activeLedgerId: null,
    status: 'idle',
    error: null,
    hasBootstrapped: false,
  }),
  getters: {
    isAuthenticated: (state) => Boolean(state.user),
    displayName: (state) => state.user?.name || state.user?.email || 'Guest',
    activeLedger: (state) => state.ledgers.find((ledger) => ledger.id === state.activeLedgerId) || null,
  },
  actions: {
    applySessionPayload(payload) {
      this.user = payload?.user || null
      this.ledgers = payload?.ledgers || []

      const storedLedgerId = Number(getStoredActiveLedgerId() || 0) || null
      const defaultLedgerId = payload?.default_ledger_id || null
      const fallbackLedgerId = this.ledgers[0]?.id || null
      const nextLedgerId = [storedLedgerId, defaultLedgerId, fallbackLedgerId].find((ledgerId) =>
        this.ledgers.some((ledger) => ledger.id === ledgerId),
      )

      this.activeLedgerId = nextLedgerId || null
      setStoredActiveLedgerId(this.activeLedgerId)
    },
    async bootstrap() {
      if (this.hasBootstrapped) {
        return this.user
      }

      this.status = 'loading'
      this.error = null

      try {
        const payload = await api.getCurrentUser()
        this.applySessionPayload(payload)
      } catch (error) {
        this.user = null
        this.ledgers = []
        this.activeLedgerId = null
        this.error = error instanceof Error ? error.message : 'Failed to load current user'
      } finally {
        this.hasBootstrapped = true
        this.status = 'ready'
      }

      return this.user
    },
    async refreshSession() {
      const payload = await api.getCurrentUser()
      this.applySessionPayload(payload)
      return payload
    },
    async loginWithGoogle({ idToken, identifier, email, name, avatarUrl }) {
      this.status = 'loading'
      this.error = null

      try {
        const payload = await api.loginWithGoogle({ idToken, identifier, email, name, avatarUrl })
        this.applySessionPayload(payload)
        return payload?.user || null
      } catch (error) {
        this.error = error instanceof Error ? error.message : 'Login failed'
        throw error
      } finally {
        this.status = 'ready'
      }
    },
    async loginDemo({ email, name }) {
      return this.loginWithGoogle({
        idToken: `dev:${email}`,
        email,
        name,
      })
    },
    setActiveLedger(ledgerId) {
      const normalizedLedgerId = Number(ledgerId)
      if (!this.ledgers.some((ledger) => ledger.id === normalizedLedgerId)) {
        return
      }

      this.activeLedgerId = normalizedLedgerId
      setStoredActiveLedgerId(normalizedLedgerId)
    },
    async createLedger(payload) {
      const response = await api.createLedger(payload)
      await this.refreshSession()
      if (response?.ledger?.id) {
        this.setActiveLedger(response.ledger.id)
      }
      return this.activeLedger
    },
    async setDefaultLedger(ledgerId) {
      await api.setDefaultLedger(ledgerId)
      await this.refreshSession()
    },
    async logout() {
      this.status = 'loading'
      this.error = null

      try {
        await api.logout()
      } finally {
        this.user = null
        this.ledgers = []
        this.activeLedgerId = null
        setStoredActiveLedgerId(null)
        this.status = 'ready'
      }
    },
  },
})
