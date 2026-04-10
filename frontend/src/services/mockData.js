const currency = 'USD'
const builtInCategoryIcons = new Set(['utensils', 'car', 'plane', 'bolt', 'heart', 'home', 'gift', 'wallet', 'stroller', 'gamepad', 'pill', 'paw', 'tag'])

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

function splitGraphemes(value) {
  const normalized = String(value || '').trim()
  if (!normalized) return []

  if (typeof Intl !== 'undefined' && typeof Intl.Segmenter === 'function') {
    return Array.from(new Intl.Segmenter(undefined, { granularity: 'grapheme' }).segment(normalized), (entry) => entry.segment)
  }

  return Array.from(normalized)
}

function normalizeCategoryIcon(value) {
  return splitGraphemes(value).join('')
}

function validateCategoryIcon(value) {
  const normalized = String(value || '').trim()
  if (builtInCategoryIcons.has(normalized)) {
    return
  }

  if (splitGraphemes(value).length !== 1) {
    throw new Error('Icon must be a single symbol or built-in icon name')
  }
}

function buildSeed() {
  const baseMonth = monthKey(today)

  return {
    sessionUser: null,
    ledgers: [
      {
        id: 1,
        name: 'Demo Ledger',
        role: 'owner',
        is_default: true,
      },
    ],
    categories: [
      { id: 1, name: 'Food', icon: 'utensils', user_id: 1, ledger_id: 1 },
      { id: 2, name: 'Transport', icon: 'car', user_id: 1, ledger_id: 1 },
      { id: 3, name: 'Travel', icon: 'plane', user_id: 1, ledger_id: 1 },
      { id: 4, name: 'Bills', icon: 'bolt', user_id: 1, ledger_id: 1 },
      { id: 5, name: 'Health', icon: 'heart', user_id: 1, ledger_id: 1 },
    ],
    collections: [
      {
        id: 1,
        name: 'Tokyo Trip',
        notes: 'Flights, hotel, and transit for the long weekend.',
        expense_category_id: 3,
        start_date: formatDate(-8),
        end_date: formatDate(-3),
        total: 0,
        user_id: 1,
        ledger_id: 1,
      },
      {
        id: 2,
        name: 'March supplies',
        notes: '',
        expense_category_id: 1,
        start_date: formatDate(-12),
        end_date: formatDate(-9),
        total: 0,
        user_id: 1,
        ledger_id: 1,
      },
    ],
    items: [
      {
        id: 1,
        merchant: 'Hotel Groove',
        amount: 220,
        expense_date: formatDate(-8),
        notes: 'Hotel',
        metadata: { receipt: true },
        expense_category_id: 3,
        expense_collection_id: 1,
        user_id: 1,
        ledger_id: 1,
        receipt_url: '',
      },
      {
        id: 2,
        merchant: 'JR East',
        amount: 48.5,
        expense_date: formatDate(-7),
        notes: 'Train',
        metadata: {},
        expense_category_id: 2,
        expense_collection_id: 1,
        user_id: 1,
        ledger_id: 1,
        receipt_url: '',
      },
      {
        id: 3,
        merchant: 'Ippudo',
        amount: 18.5,
        expense_date: formatDate(-1),
        notes: 'Ramen',
        metadata: {},
        expense_category_id: 1,
        expense_collection_id: null,
        user_id: 1,
        ledger_id: 1,
        receipt_url: '',
      },
      {
        id: 4,
        merchant: 'Comcast',
        amount: 74,
        expense_date: formatDate(-2),
        notes: 'Internet',
        metadata: {},
        expense_category_id: 4,
        expense_collection_id: null,
        user_id: 1,
        ledger_id: 1,
        receipt_url: '',
      },
      {
        id: 5,
        merchant: 'Costco',
        amount: 62.15,
        expense_date: formatDate(-4),
        notes: 'Groceries',
        metadata: {},
        expense_category_id: 1,
        expense_collection_id: 2,
        user_id: 1,
        ledger_id: 1,
        receipt_url: '',
      },
      {
        id: 6,
        merchant: 'Walgreens',
        amount: 9.2,
        expense_date: formatDate(-5),
        notes: 'Bandages',
        metadata: {},
        expense_category_id: 5,
        expense_collection_id: null,
        user_id: 1,
        ledger_id: 1,
        receipt_url: '',
      },
    ],
    counters: {
      user: 1,
      ledger: 1,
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

function userFor(id) {
  if (!id) return currentSessionUser()
  if (state.sessionUser?.id === id) return currentSessionUser()

  return {
    id,
    name: `Member ${id}`,
    avatar_url: '',
  }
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
    user: userFor(collection.user_id),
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
    user: userFor(item.user_id),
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

function listLedgers() {
  const members = listLedgerMembers()
  return state.ledgers.map((ledger) => ({
    ...deepClone(ledger),
    members,
  }))
}

function createLedger(payload) {
  const ledger = {
    id: nextId('ledger'),
    name: payload.name.trim(),
    role: 'owner',
    is_default: state.ledgers.length === 0,
  }

  if (ledger.is_default) {
    state.ledgers.forEach((entry) => { entry.is_default = false })
  }

  state.ledgers.unshift(ledger)
  return { ledger: deepClone(ledger) }
}

function setDefaultLedger({ ledgerId }) {
  state.ledgers = state.ledgers.map((ledger) => ({
    ...ledger,
    is_default: ledger.id === Number(ledgerId),
  }))

  const ledger = state.ledgers.find((entry) => entry.id === Number(ledgerId))
  return {
    ledger: deepClone(ledger),
    default_ledger_id: ledger?.id || null,
  }
}

function listLedgerMembers() {
  return [
    {
      id: 100,
      name: state.sessionUser?.name || 'Demo user',
      email: state.sessionUser?.email || 'demo@example.com',
      avatar_url: state.sessionUser?.avatar_url || '',
      role: 'owner',
    },
  ]
}

function addLedgerMember(payload) {
  return {
    member: {
      id: 999,
      user_id: 999,
      email: payload.email,
      name: payload.email?.split('@')[0] || 'Invited user',
      avatar_url: '',
      role: 'member',
      is_default: false,
    },
  }
}

function updateProfile(payload) {
  const current = readMockSession() || {
    id: 100,
    email: 'demo@example.com',
    name: 'Demo user',
    avatar_url: '',
    identifier: 'mock-google-sub',
  }

  const user = writeMockSession({
    ...current,
    name: payload.name || current.name,
  })

  return {
    user,
    ledgers: listLedgers(),
    default_ledger_id: state.ledgers.find((ledger) => ledger.is_default)?.id || null,
  }
}

function validateLedgerName({ name, exclude_id }) {
  const normalized = String(name || '').trim().toLowerCase()
  const clash = state.ledgers.find((ledger) => ledger.id !== Number(exclude_id || 0) && ledger.name.trim().toLowerCase() === normalized)
  return {
    available: Boolean(normalized) && !clash,
    message: !normalized ? 'Required' : clash ? 'Already used' : 'Available',
  }
}

function lookupUserByEmail({ email }) {
  const normalized = String(email || '').trim().toLowerCase()
  if (!normalized || normalized === 'missing@example.com') {
    throw new Error('User not found')
  }

  return {
    user: {
      id: 501,
      email: normalized,
      name: normalized.split('@')[0],
      avatar_url: '',
    },
  }
}

function createCategory(payload) {
  const normalizedName = String(payload.name || '').trim().toLowerCase()
  const duplicate = state.categories.find((entry) => entry.name.trim().toLowerCase() === normalizedName)
  if (duplicate) {
    throw new Error('Name has already been taken')
  }

  validateCategoryIcon(payload.icon)

  const category = {
    id: nextId('category'),
    name: payload.name.trim(),
    icon: normalizeCategoryIcon(payload.icon),
    user_id: 1,
    ledger_id: 1,
  }

  state.categories.unshift(category)
  return deepClone(category)
}

function updateCategory(id, payload) {
  const category = state.categories.find((entry) => entry.id === Number(id))
  if (!category) return null

  if (payload.name !== undefined) {
    const normalizedName = String(payload.name || '').trim().toLowerCase()
    const duplicate = state.categories.find((entry) => entry.id !== Number(id) && entry.name.trim().toLowerCase() === normalizedName)
    if (duplicate) {
      throw new Error('Name has already been taken')
    }
    category.name = payload.name.trim()
  }
  if (payload.icon !== undefined) {
    validateCategoryIcon(payload.icon)
    category.icon = normalizeCategoryIcon(payload.icon)
  }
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
    notes: payload.notes?.trim() || '',
    expense_category_id: Number(payload.expense_category_id),
    start_date: payload.start_date || todayIso,
    end_date: payload.end_date || payload.start_date || todayIso,
    total: Number(payload.total || 0),
    user_id: 1,
    ledger_id: 1,
  }

  state.collections.unshift(collection)
  return normalizeCollection(collection)
}

function updateCollection(id, payload) {
  const collection = state.collections.find((entry) => entry.id === Number(id))
  if (!collection) return null

  if (payload.name !== undefined) collection.name = payload.name.trim()
  if (payload.notes !== undefined) collection.notes = payload.notes.trim()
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
    merchant: payload.merchant.trim(),
    amount: Number(payload.amount),
    expense_date: payload.expense_date || todayIso,
    notes: payload.notes?.trim() || '',
    metadata: payload.metadata || {},
    expense_category_id: Number(payload.expense_category_id),
    expense_collection_id: payload.expense_collection_id ? Number(payload.expense_collection_id) : null,
    user_id: 1,
    ledger_id: 1,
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

  if (payload.merchant !== undefined) item.merchant = payload.merchant.trim()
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

function buildPeriod(params = {}) {
  const type = params.period_type || 'month'
  const anchorMonth = params.anchor_month || monthKey(today)

  if (type === 'week') {
    return {
      type,
      label: 'This week',
      start_date: formatDate(-6),
      end_date: todayIso,
      is_current: true,
    }
  }

  if (type === 'ytd') {
    return {
      type,
      label: 'Year to date',
      start_date: `${today.getFullYear()}-01-01`,
      end_date: todayIso,
      is_current: true,
    }
  }

  return {
    type,
    label: new Date(`${anchorMonth}-01T00:00:00`).toLocaleDateString(undefined, { month: 'long', year: 'numeric' }),
    start_date: `${anchorMonth}-01`,
    end_date: new Date(new Date(`${anchorMonth}-01T00:00:00`).getFullYear(), new Date(`${anchorMonth}-01T00:00:00`).getMonth() + 1, 0).toISOString().slice(0, 10),
    is_current: anchorMonth === monthKey(today),
  }
}

function buildSummaryOverview(params = {}) {
  const period = buildPeriod(params)
  const summary = buildSummary(params.anchor_month || monthKey(today))

  return {
    period,
    totals: {
      expense: summary.total,
      items_count: state.items.length,
      groups_count: state.collections.length,
    },
  }
}

function buildSpendingTrend(params = {}) {
  const monthsWindow = Number(params.months || 6)
  const anchorMonth = params.anchor_month || monthKey(today)
  const anchor = new Date(`${anchorMonth}-01T00:00:00`)
  const points = []

  for (let index = monthsWindow - 1; index >= 0; index -= 1) {
    const date = new Date(anchor)
    date.setMonth(date.getMonth() - index)
    const month = date.toISOString().slice(0, 7)
    const total = buildSummary(month).total
    points.push({ month, total })
  }

  const series = [
    {
      key: 'current',
      label: 'Current range',
      points,
    },
  ]

  if (params.compare === 'last_month' || params.compare === 'last_3_months') {
    const offset = params.compare === 'last_month' ? 1 : 3
    const comparePoints = []
    for (let index = monthsWindow - 1; index >= 0; index -= 1) {
      const date = new Date(anchor)
      date.setMonth(date.getMonth() - index - offset)
      const month = date.toISOString().slice(0, 7)
      const total = buildSummary(month).total
      comparePoints.push({ month, total })
    }

    series.push({
      key: 'compare',
      label: params.compare === 'last_month' ? 'Previous month window' : 'Previous 3-month window',
      points: comparePoints,
    })
  }

  return {
    granularity: 'month',
    range: {
      start_month: points[0]?.month,
      end_month: points.at(-1)?.month,
    },
    series,
  }
}

function buildAnalyticsFilters() {
  return {
    categories: [
      { id: null, name: 'All categories', icon: null },
      ...state.categories.map((category) => ({ id: category.id, name: category.name, icon: category.icon })),
    ],
    compare_options: [
      { value: 'none', label: 'No comparison' },
      { value: 'last_month', label: 'Compare with last month' },
      { value: 'last_3_months', label: 'Compare with last 3 months' },
    ],
    trend_windows: [
      { value: 6, label: 'Last 6 months' },
      { value: 12, label: 'Last 12 months' },
    ],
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
        user: userFor(collection.user_id),
        subtitle: `${items.length} item${items.length === 1 ? '' : 's'}`,
        notes: '',
        expense_items: items.map((item) => ({
          id: item.id,
          merchant: item.merchant,
          amount: money(item.amount),
          expense_date: item.expense_date,
          expense_collection_id: collection.id,
          notes: item.notes || '',
          category: categoryFor(item.expense_category_id)
            ? {
                id: categoryFor(item.expense_category_id).id,
                name: categoryFor(item.expense_category_id).name,
                icon: categoryFor(item.expense_category_id).icon,
              }
            : null,
          user: userFor(item.user_id),
        })),
      }
    }),
    ...standaloneItems.map((item) => {
      const category = categoryFor(item.expense_category_id)
      return {
        record_type: 'item',
        id: item.id,
        title: item.merchant,
        amount: money(item.amount),
        date: item.expense_date,
        category: category
          ? {
              id: category.id,
              name: category.name,
              icon: category.icon,
            }
          : null,
        user: userFor(item.user_id),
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

function getMerchantSuggestions({ expense_category_id, query = '' }) {
  const categoryId = Number(expense_category_id)
  const normalizedQuery = query.trim().toLowerCase()
  const cutoff = new Date(today)
  cutoff.setMonth(cutoff.getMonth() - 2)
  const cutoffIso = cutoff.toISOString().slice(0, 10)

  const merchants = state.items
    .filter((item) => item.expense_category_id === categoryId)
    .filter((item) => item.expense_date >= cutoffIso)
    .filter((item) => item.merchant)
    .filter((item) => item.merchant.toLowerCase().startsWith(normalizedQuery))
    .sort((left, right) => right.expense_date.localeCompare(left.expense_date))
    .reduce((list, item) => {
      if (!list.some((entry) => entry.merchant === item.merchant)) {
        list.push({ merchant: item.merchant, usage_count: 1 })
      }
      return list
    }, [])

  return { merchants: merchants.slice(0, 8) }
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
          ledgers: listLedgers(),
          default_ledger_id: state.ledgers.find((ledger) => ledger.is_default)?.id || null,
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
      ledgers: listLedgers(),
      default_ledger_id: state.ledgers.find((ledger) => ledger.is_default)?.id || null,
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
  listLedgers,
  createLedger,
  validateLedgerName,
  setDefaultLedger,
  listLedgerMembers,
  addLedgerMember,
  lookupUserByEmail,
  updateProfile,
  createCategory,
  updateCategory,
  deleteCategory,
  listCollections,
  createCollection,
  updateCollection,
  deleteCollection,
  listItems,
  getMerchantSuggestions,
  createItem,
  updateItem,
  deleteItem,
  getMonthlySummary: ({ month }) => buildSummary(month),
  getAnalyticsSummaryOverview: (params = {}) => buildSummaryOverview(params),
  getAnalyticsSpendingTrend: (params = {}) => buildSpendingTrend(params),
  getAnalyticsCategoryBreakdown: (params = {}) => buildSummary(params.anchor_month || monthKey(today)),
  getAnalyticsFilters: () => buildAnalyticsFilters(),
  getCombinedList: (params = {}) =>
    buildCombinedList({
      search: params.search || '',
      sort: params.sort || 'recent',
      page: params.page || 1,
      per_page: params.per_page || 10,
    }),
  reset: resetMockState,
}
