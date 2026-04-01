const currency = 'USD'

const today = new Date()
const todayIso = today.toISOString().slice(0, 10)

function formatDate(offsetDays = 0) {
  const date = new Date(today)
  date.setDate(date.getDate() + offsetDays)
  return date.toISOString().slice(0, 10)
}

function monthKey(date = new Date()) {
  return date.toISOString().slice(0, 7)
}

function money(value) {
  return Number(value || 0).toFixed(2)
}

function deepClone(value) {
  return typeof structuredClone === 'function' ? structuredClone(value) : JSON.parse(JSON.stringify(value))
}

function buildSeed() {
  const baseMonth = monthKey(today)

  return {
    sessionUser: null,
    categories: [
      { id: 1, name: 'Food', icon: 'utensils', user_id: 1 },
      { id: 2, name: 'Transport', icon: 'car', user_id: 1 },
      { id: 3, name: 'Travel', icon: 'plane', user_id: 1 },
      { id: 4, name: 'Bills', icon: 'bolt', user_id: 1 },
      { id: 5, name: 'Health', icon: 'heart', user_id: 1 },
    ],
    collections: [
      {
        id: 1,
        name: 'Tokyo Trip',
        expense_category_id: 3,
        start_date: formatDate(-8),
        end_date: formatDate(-3),
        total: 0,
        user_id: 1,
      },
      {
        id: 2,
        name: 'March supplies',
        expense_category_id: 1,
        start_date: formatDate(-12),
        end_date: formatDate(-9),
        total: 0,
        user_id: 1,
      },
    ],
    items: [
      {
        id: 1,
        name: 'Hotel',
        amount: 220,
        expense_date: formatDate(-8),
        notes: 'Shibuya stay',
        metadata: { receipt: true },
        expense_category_id: 3,
        expense_collection_id: 1,
        user_id: 1,
        receipt_url: '',
      },
      {
        id: 2,
        name: 'Train card top-up',
        amount: 48.5,
        expense_date: formatDate(-7),
        notes: '',
        metadata: {},
        expense_category_id: 2,
        expense_collection_id: 1,
        user_id: 1,
        receipt_url: '',
      },
      {
        id: 3,
        name: 'Lunch',
        amount: 18.5,
        expense_date: formatDate(-1),
        notes: 'Ramen near the office',
        metadata: {},
        expense_category_id: 1,
        expense_collection_id: null,
        user_id: 1,
        receipt_url: '',
      },
      {
        id: 4,
        name: 'Internet',
        amount: 74,
        expense_date: formatDate(-2),
        notes: 'Monthly plan',
        metadata: {},
        expense_category_id: 4,
        expense_collection_id: null,
        user_id: 1,
        receipt_url: '',
      },
      {
        id: 5,
        name: 'Groceries',
        amount: 62.15,
        expense_date: formatDate(-4),
        notes: '',
        metadata: {},
        expense_category_id: 1,
        expense_collection_id: 2,
        user_id: 1,
        receipt_url: '',
      },
      {
        id: 6,
        name: 'Bandages',
        amount: 9.2,
        expense_date: formatDate(-5),
        notes: 'Pharmacy',
        metadata: {},
        expense_category_id: 5,
        expense_collection_id: null,
        user_id: 1,
        receipt_url: '',
      },
    ],
    counters: {
      user: 1,
      category: 5,
      collection: 2,
      item: 6,
    },
    meta: {
      currency,
      month: baseMonth,
    },
  }
}

let state = buildSeed()

function nextId(kind) {
  state.counters[kind] += 1
  return state.counters[kind]
}

function categoryFor(id) {
  return state.categories.find((category) => category.id === id) ?? null
}

function collectionItems(collectionId) {
  return state.items.filter((item) => item.expense_collection_id === collectionId)
}

function recalculateCollection(collectionId) {
  const collection = state.collections.find((entry) => entry.id === collectionId)

  if (!collection) {
    return null
  }

  const items = collectionItems(collectionId)

  if (!items.length) {
    collection.total = 0
    return collection
  }

  const dates = items.map((item) => item.expense_date).sort()
  collection.total = Number(items.reduce((sum, item) => sum + Number(item.amount), 0).toFixed(2))
  collection.start_date = dates[0]
  collection.end_date = dates.at(-1)

  return collection
}

function normalizeCollection(collection) {
  if (!collection) {
    return null
  }

  const items = collectionItems(collection.id)
  const category = categoryFor(collection.expense_category_id)

  return {
    ...deepClone(collection),
    total: money(collection.total),
    items_count: items.length,
    category: category
      ? {
          id: category.id,
          name: category.name,
          icon: category.icon,
        }
      : null,
  }
}

function normalizeItem(item) {
  const category = categoryFor(item.expense_category_id)
  const collection = item.expense_collection_id ? state.collections.find((entry) => entry.id === item.expense_collection_id) : null

  return {
    ...deepClone(item),
    amount: money(item.amount),
    category: category
      ? {
          id: category.id,
          name: category.name,
          icon: category.icon,
        }
      : null,
    collection: collection
      ? {
          id: collection.id,
          name: collection.name,
        }
      : null,
  }
}

function currentSessionUser() {
  return state.sessionUser ? deepClone(state.sessionUser) : null
}

function setSessionUser(user) {
  state.sessionUser = user ? deepClone(user) : null
  return currentSessionUser()
}

function clearSession() {
  state.sessionUser = null
}

function listCategories() {
  return deepClone(state.categories)
}

function createCategory(payload) {
  const category = {
    id: nextId('category'),
    name: payload.name.trim(),
    icon: payload.icon?.trim() || 'tag',
    user_id: 1,
  }

  state.categories.unshift(category)
  return deepClone(category)
}

function updateCategory(id, payload) {
  const category = state.categories.find((entry) => entry.id === Number(id))
  if (!category) return null

  category.name = payload.name?.trim() ?? category.name
  category.icon = payload.icon?.trim() ?? category.icon
  return deepClone(category)
}

function deleteCategory(id) {
  const index = state.categories.findIndex((entry) => entry.id === Number(id))
  if (index < 0) return false

  state.categories.splice(index, 1)
  return true
}

function listCollections() {
  return state.collections.map((collection) => normalizeCollection(collection))
}

function createCollection(payload) {
  const collection = {
    id: nextId('collection'),
    name: payload.name.trim(),
    expense_category_id: Number(payload.expense_category_id),
    start_date: payload.start_date || todayIso,
    end_date: payload.end_date || payload.start_date || todayIso,
    total: Number(payload.total || 0),
    user_id: 1,
  }

  state.collections.unshift(collection)
  return normalizeCollection(collection)
}

function updateCollection(id, payload) {
  const collection = state.collections.find((entry) => entry.id === Number(id))
  if (!collection) return null

  if (payload.name !== undefined) collection.name = payload.name.trim()
  if (payload.expense_category_id !== undefined) collection.expense_category_id = Number(payload.expense_category_id)
  if (payload.start_date !== undefined) collection.start_date = payload.start_date
  if (payload.end_date !== undefined) collection.end_date = payload.end_date
  if (payload.total !== undefined) collection.total = Number(payload.total)

  return normalizeCollection(collection)
}

function deleteCollection(id) {
  const numericId = Number(id)
  const collectionIndex = state.collections.findIndex((entry) => entry.id === numericId)
  if (collectionIndex < 0) return false

  state.items = state.items.map((item) => {
    if (item.expense_collection_id === numericId) {
      return { ...item, expense_collection_id: null }
    }
    return item
  })

  state.collections.splice(collectionIndex, 1)
  return true
}

function listItems() {
  return state.items.map((item) => normalizeItem(item))
}

function createItem(payload) {
  const item = {
    id: nextId('item'),
    name: payload.name.trim(),
    amount: Number(payload.amount),
    expense_date: payload.expense_date || todayIso,
    notes: payload.notes?.trim() || '',
    metadata: payload.metadata || {},
    expense_category_id: Number(payload.expense_category_id),
    expense_collection_id: payload.expense_collection_id ? Number(payload.expense_collection_id) : null,
    user_id: 1,
    receipt_url: payload.receipt_url || '',
  }

  state.items.unshift(item)

  if (item.expense_collection_id) {
    recalculateCollection(item.expense_collection_id)
  }

  return normalizeItem(item)
}

function updateItem(id, payload) {
  const item = state.items.find((entry) => entry.id === Number(id))
  if (!item) return null

  const previousCollectionId = item.expense_collection_id

  if (payload.name !== undefined) item.name = payload.name.trim()
  if (payload.amount !== undefined) item.amount = Number(payload.amount)
  if (payload.expense_date !== undefined) item.expense_date = payload.expense_date
  if (payload.notes !== undefined) item.notes = payload.notes.trim()
  if (payload.metadata !== undefined) item.metadata = payload.metadata
  if (payload.expense_category_id !== undefined) item.expense_category_id = Number(payload.expense_category_id)
  if (payload.expense_collection_id !== undefined) item.expense_collection_id = payload.expense_collection_id ? Number(payload.expense_collection_id) : null
  if (payload.receipt_url !== undefined) item.receipt_url = payload.receipt_url

  if (previousCollectionId) {
    recalculateCollection(previousCollectionId)
  }

  if (item.expense_collection_id) {
    recalculateCollection(item.expense_collection_id)
  }

  return normalizeItem(item)
}

function deleteItem(id) {
  const numericId = Number(id)
  const index = state.items.findIndex((entry) => entry.id === numericId)
  if (index < 0) return false

  const item = state.items[index]
  if (item.expense_collection_id) {
    recalculateCollection(item.expense_collection_id)
  }

  state.items.splice(index, 1)
  return true
}

function buildSummary(month) {
  const monthKeyValue = month || state.meta.month
  const monthItems = state.items.filter((item) => item.expense_date.startsWith(monthKeyValue))
  const total = monthItems.reduce((sum, item) => sum + Number(item.amount), 0)
  const totalsByCategory = new Map()

  monthItems.forEach((item) => {
    const category = categoryFor(item.expense_category_id)
    const entry = totalsByCategory.get(item.expense_category_id) ?? {
      category_id: category?.id ?? item.expense_category_id,
      name: category?.name ?? 'Uncategorized',
      icon: category?.icon ?? 'tag',
      total: 0,
    }

    entry.total += Number(item.amount)
    totalsByCategory.set(item.expense_category_id, entry)
  })

  const categories = Array.from(totalsByCategory.values())
    .sort((a, b) => b.total - a.total)
    .map((entry) => ({
      ...entry,
      total: money(entry.total),
      percentage: total > 0 ? Number(((entry.total / total) * 100).toFixed(1)) : 0,
    }))

  return {
    month: monthKeyValue,
    currency,
    total: money(total),
    categories,
  }
}

function buildCombinedList({ search = '', sort = 'recent', page = 1, per_page = 10 }) {
  const query = search.trim().toLowerCase()
  const standaloneItems = state.items.filter((item) => !item.expense_collection_id)
  const normalized = [
    ...state.collections.map((collection) => {
      const category = categoryFor(collection.expense_category_id)
      const items = collectionItems(collection.id)
      const latestDate = items.map((item) => item.expense_date).sort().at(-1) || collection.end_date || collection.start_date

      return {
        record_type: 'collection',
        id: collection.id,
        title: collection.name,
        amount: money(collection.total),
        date: latestDate,
        category: category
          ? {
              id: category.id,
              name: category.name,
              icon: category.icon,
            }
          : null,
        subtitle: `${items.length} item${items.length === 1 ? '' : 's'}`,
        notes: '',
      }
    }),
    ...standaloneItems.map((item) => {
      const category = categoryFor(item.expense_category_id)
      return {
        record_type: 'item',
        id: item.id,
        title: item.name,
        amount: money(item.amount),
        date: item.expense_date,
        category: category
          ? {
              id: category.id,
              name: category.name,
              icon: category.icon,
            }
          : null,
        subtitle: item.notes || 'Standalone expense',
        notes: item.notes || '',
      }
    }),
  ]

  const filtered = query
    ? normalized.filter((entry) => {
        const haystack = [entry.title, entry.amount, entry.date, entry.category?.name ?? '', entry.subtitle]
          .join(' ')
          .toLowerCase()
        return haystack.includes(query)
      })
    : normalized

  const sorted = [...filtered].sort((a, b) => {
    if (sort === 'amount_desc') return Number(b.amount) - Number(a.amount)
    if (sort === 'amount_asc') return Number(a.amount) - Number(b.amount)
    if (sort === 'name') return a.title.localeCompare(b.title)
    return b.date.localeCompare(a.date)
  })

  const pageSize = Number(per_page)
  const pageNumber = Number(page)
  const start = (pageNumber - 1) * pageSize
  const items = sorted.slice(start, start + pageSize)

  return {
    page: pageNumber,
    has_next_page: start + pageSize < sorted.length,
    items,
  }
}

function readMockSession() {
  if (typeof window === 'undefined') {
    return currentSessionUser()
  }

  const raw = window.localStorage.getItem('expense_tracker_mock_session')
  if (!raw) {
    return currentSessionUser()
  }

  try {
    const parsed = JSON.parse(raw)
    if (!parsed) {
      return currentSessionUser()
    }
    state.sessionUser = parsed
    return currentSessionUser()
  } catch {
    return currentSessionUser()
  }
}

function writeMockSession(user) {
  state.sessionUser = user ? deepClone(user) : null
  if (typeof window !== 'undefined') {
    if (user) {
      window.localStorage.setItem('expense_tracker_mock_session', JSON.stringify(user))
    } else {
      window.localStorage.removeItem('expense_tracker_mock_session')
    }
  }
  return currentSessionUser()
}

function resetMockState() {
  state = buildSeed()
  if (typeof window !== 'undefined') {
    window.localStorage.removeItem('expense_tracker_mock_session')
  }
  return currentSessionUser()
}

export const mockApi = {
  currency,
  getCurrentUser: () => {
    const user = readMockSession()
    return user
      ? {
          user,
          ledgers: [
            {
              id: 1,
              name: 'Demo Ledger',
              role: 'owner',
              is_default: true,
            },
          ],
          default_ledger_id: 1,
        }
      : { user: null, ledgers: [], default_ledger_id: null }
  },
  loginWithGoogle: ({ email, name, identifier }) => {
    const user = writeMockSession({
      id: 100,
      email: email || 'demo@example.com',
      name: name || 'Demo user',
      avatar_url: '',
      identifier: identifier || 'mock-google-sub',
    })
    return {
      user,
      ledgers: [
        {
          id: 1,
          name: 'Demo Ledger',
          role: 'owner',
          is_default: true,
        },
      ],
      default_ledger_id: 1,
    }
  },
  logout: () => {
    clearSession()
    if (typeof window !== 'undefined') {
      window.localStorage.removeItem('expense_tracker_mock_session')
    }
    return null
  },
  listCategories,
  createCategory,
  updateCategory,
  deleteCategory,
  listCollections,
  createCollection,
  updateCollection,
  deleteCollection,
  listItems,
  createItem,
  updateItem,
  deleteItem,
  getMonthlySummary: ({ month }) => buildSummary(month),
  getCombinedList: (params = {}) =>
    buildCombinedList({
      search: params.search || '',
      sort: params.sort || 'recent',
      page: params.page || 1,
      per_page: params.per_page || 10,
    }),
  reset: resetMockState,
}
