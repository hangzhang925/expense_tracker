const GOOGLE_IDENTITY_SCRIPT_URL = 'https://accounts.google.com/gsi/client'

let googleIdentityScriptPromise

function decodeBase64UrlSegment(segment) {
  const normalized = segment.replace(/-/g, '+').replace(/_/g, '/')
  const padding = '='.repeat((4 - (normalized.length % 4)) % 4)
  const binary = window.atob(`${normalized}${padding}`)
  const bytes = Uint8Array.from(binary, (character) => character.charCodeAt(0))
  return new TextDecoder().decode(bytes)
}

export function decodeGoogleIdToken(idToken) {
  const [, payload] = idToken.split('.')

  if (!payload) {
    throw new Error('Google returned an invalid ID token')
  }

  const claims = JSON.parse(decodeBase64UrlSegment(payload))

  return {
    idToken,
    identifier: claims.sub,
    email: claims.email,
    name: claims.name,
    avatarUrl: claims.picture,
    raw: claims,
  }
}

export function loadGoogleIdentityScript() {
  if (typeof window === 'undefined') {
    return Promise.reject(new Error('Google Sign-In is only available in the browser'))
  }

  if (window.google?.accounts?.id) {
    return Promise.resolve(window.google)
  }

  if (!googleIdentityScriptPromise) {
    googleIdentityScriptPromise = new Promise((resolve, reject) => {
      const existingScript = document.querySelector(`script[src="${GOOGLE_IDENTITY_SCRIPT_URL}"]`)

      if (existingScript) {
        existingScript.addEventListener('load', () => resolve(window.google), { once: true })
        existingScript.addEventListener('error', () => reject(new Error('Failed to load Google Sign-In SDK')), { once: true })
        return
      }

      const script = document.createElement('script')
      script.src = GOOGLE_IDENTITY_SCRIPT_URL
      script.async = true
      script.defer = true
      script.onload = () => resolve(window.google)
      script.onerror = () => reject(new Error('Failed to load Google Sign-In SDK'))
      document.head.appendChild(script)
    })
  }

  return googleIdentityScriptPromise
}

export async function renderGoogleSignInButton(element, callback) {
  const clientId = import.meta.env.VITE_GOOGLE_CLIENT_ID

  if (!clientId) {
    throw new Error('Missing VITE_GOOGLE_CLIENT_ID')
  }

  if (!element) {
    throw new Error('Google Sign-In container is not available')
  }

  const google = await loadGoogleIdentityScript()

  google.accounts.id.initialize({
    client_id: clientId,
    callback,
    ux_mode: 'popup',
  })

  element.replaceChildren()
  const measuredWidth = Math.floor(element.getBoundingClientRect().width || element.clientWidth || element.offsetWidth || 0)

  google.accounts.id.renderButton(element, {
    type: 'standard',
    theme: 'outline',
    text: 'continue_with',
    shape: 'pill',
    size: 'large',
    width: Math.max(220, Math.min(measuredWidth, 400)),
    logo_alignment: 'left',
  })
}
