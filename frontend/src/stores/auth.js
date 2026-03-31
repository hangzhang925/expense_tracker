import { defineStore } from 'pinia'

import { api } from '../services/api'

function getStoredDemoUser() {
  if (typeof window === 'undefined') {
    return null
  }

  const raw = window.localStorage.getItem('expense_tracker_demo_user')
  if (!raw) {
    return null
  }

  try {
    return JSON.parse(raw)
  } catch {
    return null
  }
}

function setStoredDemoUser(user) {
  if (typeof window === 'undefined') {
    return
  }

  if (user) {
    window.localStorage.setItem('expense_tracker_demo_user', JSON.stringify(user))
  } else {
    window.localStorage.removeItem('expense_tracker_demo_user')
  }
}

export const useAuthStore = defineStore('auth', {
  state: () => ({
    user: null,
    status: 'idle',
    error: null,
    hasBootstrapped: false,
  }),
  getters: {
    isAuthenticated: (state) => Boolean(state.user),
    displayName: (state) => state.user?.name || state.user?.email || 'Guest',
  },
  actions: {
    async bootstrap() {
      if (this.hasBootstrapped) {
        return this.user
      }

      this.status = 'loading'
      this.error = null

      try {
        const user = await api.getCurrentUser()
        this.user = user || getStoredDemoUser()
      } catch (error) {
        const demoUser = getStoredDemoUser()
        this.user = demoUser
        if (!demoUser) {
          this.error = error instanceof Error ? error.message : 'Failed to load current user'
        }
      } finally {
        this.hasBootstrapped = true
        this.status = 'ready'
      }

      return this.user
    },
    async loginWithGoogle({ idToken, email, name }) {
      this.status = 'loading'
      this.error = null

      try {
        const user = await api.loginWithGoogle({ idToken, email, name })
        this.user = user
        setStoredDemoUser(user)
        return user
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
    async logout() {
      this.status = 'loading'
      this.error = null

      try {
        await api.logout()
      } finally {
        this.user = null
        setStoredDemoUser(null)
        this.status = 'ready'
      }
    },
  },
})
