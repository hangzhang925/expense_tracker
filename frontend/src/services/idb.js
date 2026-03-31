const DB_NAME = 'expense_tracker_frontend_cache'
const STORE_NAME = 'cache'

const hasIndexedDb = typeof indexedDB !== 'undefined'

function openDatabase() {
  return new Promise((resolve, reject) => {
    if (!hasIndexedDb) {
      resolve(null)
      return
    }

    const request = indexedDB.open(DB_NAME, 1)

    request.onupgradeneeded = () => {
      request.result.createObjectStore(STORE_NAME, { keyPath: 'key' })
    }

    request.onsuccess = () => resolve(request.result)
    request.onerror = () => reject(request.error)
  })
}

export async function cacheRead(key) {
  if (!hasIndexedDb) {
    const raw = window.localStorage.getItem(`${DB_NAME}:${key}`)
    return raw ? JSON.parse(raw).value : null
  }

  const db = await openDatabase()
  if (!db) {
    return null
  }

  return new Promise((resolve, reject) => {
    const tx = db.transaction(STORE_NAME, 'readonly')
    const store = tx.objectStore(STORE_NAME)
    const request = store.get(key)

    request.onsuccess = () => resolve(request.result?.value ?? null)
    request.onerror = () => reject(request.error)
    tx.onerror = () => reject(tx.error)
  })
}

export async function cacheWrite(key, value) {
  const record = {
    key,
    value,
    updatedAt: new Date().toISOString(),
  }

  if (!hasIndexedDb) {
    window.localStorage.setItem(`${DB_NAME}:${key}`, JSON.stringify(record))
    return record
  }

  const db = await openDatabase()
  if (!db) {
    return record
  }

  await new Promise((resolve, reject) => {
    const tx = db.transaction(STORE_NAME, 'readwrite')
    const store = tx.objectStore(STORE_NAME)
    const request = store.put(record)

    request.onsuccess = () => resolve(request.result)
    request.onerror = () => reject(request.error)
    tx.onerror = () => reject(tx.error)
  })

  return record
}

export async function cacheDelete(key) {
  if (!hasIndexedDb) {
    window.localStorage.removeItem(`${DB_NAME}:${key}`)
    return
  }

  const db = await openDatabase()
  if (!db) {
    return
  }

  await new Promise((resolve, reject) => {
    const tx = db.transaction(STORE_NAME, 'readwrite')
    const store = tx.objectStore(STORE_NAME)
    const request = store.delete(key)

    request.onsuccess = () => resolve(request.result)
    request.onerror = () => reject(request.error)
    tx.onerror = () => reject(tx.error)
  })
}
