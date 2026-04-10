import { createApp } from 'vue'
import { createPinia } from 'pinia'
import { createRouter, createWebHistory } from 'vue-router'
import { registerSW } from 'virtual:pwa-register'

import App from './App.vue'
import { routes } from './router'
import { useAuthStore } from './stores/auth'
import './styles.css'

function updateViewportHeight() {
  document.documentElement.style.setProperty('--app-height', `${window.innerHeight}px`)
}

function updateKeyboardOffset() {
  const viewportHeight = window.visualViewport?.height || window.innerHeight
  const viewportTop = window.visualViewport?.offsetTop || 0
  const keyboardOffset = Math.max(0, window.innerHeight - viewportHeight - viewportTop)
  document.documentElement.style.setProperty('--keyboard-offset', `${keyboardOffset}px`)
}

if (typeof window !== 'undefined') {
  updateViewportHeight()
  updateKeyboardOffset()
  window.addEventListener('resize', updateViewportHeight)
  window.addEventListener('resize', updateKeyboardOffset)
  window.visualViewport?.addEventListener('resize', updateKeyboardOffset)
  window.visualViewport?.addEventListener('scroll', updateKeyboardOffset)

  const blockGestureZoom = (event) => {
    event.preventDefault()
  }

  document.addEventListener('gesturestart', blockGestureZoom, { passive: false })
  document.addEventListener('gesturechange', blockGestureZoom, { passive: false })
  document.addEventListener('gestureend', blockGestureZoom, { passive: false })
}

const app = createApp(App)
const pinia = createPinia()
const router = createRouter({
  history: createWebHistory(),
  routes,
})

registerSW({ immediate: true })

app.use(pinia)

const auth = useAuthStore()

router.beforeEach(async (to) => {
  if (!auth.hasBootstrapped) {
    await auth.bootstrap()
  }

  if (to.meta.requiresAuth && !auth.isAuthenticated) {
    return {
      name: 'login',
    }
  }

  if (to.name === 'login' && auth.isAuthenticated) {
    return { name: 'expense' }
  }

  return true
})

app.use(router)
app.mount('#app')
