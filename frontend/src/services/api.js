import { mockApi } from './mockData'

const API_BASE_URL = import.meta.env.VITE_API_BASE_URL ?? ''
const USE_MOCKS = import.meta.env.VITE_USE_MOCKS === 'true'

function normalizeError(error) {
  return error instanceof Error ? error : new Error(String(error || 'Request failed'))
}

function ledgerPath(ledgerId, path) {
  if (!ledgerId) {
    throw new Error('Active ledger is required')
  }

  return `/ledgers/${ledgerId}${path}`
}

async function parseResponse(response) {
  if (response.status === 204) {
    return null
  }

  const contentType = response.headers.get('content-type') || ''
  if (contentType.includes('application/json')) {
    return response.json()
  }

  return response.text()
}

function createRequestOptions(options = {}) {
  const requestOptions = {
    credentials: 'include',
    headers: {
      Accept: 'application/json',
      ...(options.headers || {}),
    },
    ...options,
  }

  if (requestOptions.body instanceof FormData) {
    delete requestOptions.headers['Content-Type']
  } else if (requestOptions.body && !requestOptions.headers['Content-Type']) {
    requestOptions.headers['Content-Type'] = 'application/json'
  }

  return requestOptions
}

async function request(path, options = {}) {
  const response = await fetch(`${API_BASE_URL}${path}`, createRequestOptions(options))

  if (!response.ok) {
    const payload = await parseResponse(response).catch(() => null)
    const message = payload?.error?.message || payload?.message || payload?.error || `Request failed (${response.status})`
    throw new Error(message)
  }

  return parseResponse(response)
}

async function safeRequest(path, options, mockMethod, mockArgs) {
  if (USE_MOCKS) {
    return mockApi[mockMethod](mockArgs)
  }

  try {
    return await request(path, options)
  } catch (error) {
    if (USE_MOCKS) {
      return mockApi[mockMethod](mockArgs)
    }
    throw normalizeError(error)
  }
}

function jsonBody(payload) {
  return JSON.stringify(payload)
}

function buildProfileBody(payload) {
  const profile = {
    name: payload.name,
  }

  if (payload.avatar instanceof File) {
    const formData = new FormData()

    Object.entries(profile).forEach(([key, value]) => {
      if (value !== null && value !== undefined && value !== '') {
        formData.append(`profile[${key}]`, value)
      }
    })

    formData.append('profile[avatar]', payload.avatar)
    return formData
  }

  return jsonBody({ profile })
}

function buildExpenseItemBody(payload) {
  const expenseItem = {
    merchant: payload.merchant,
    amount: payload.amount,
    expense_date: payload.expense_date,
    notes: payload.notes,
    expense_category_id: payload.expense_category_id,
    expense_collection_id: payload.expense_collection_id,
    metadata: payload.metadata || {},
  }

  if (payload.receipt instanceof File) {
    const formData = new FormData()

    Object.entries(expenseItem).forEach(([key, value]) => {
      if (value === null || value === undefined || value === '') {
        return
      }

      if (key === 'metadata') {
        Object.entries(value).forEach(([nestedKey, nestedValue]) => {
          formData.append(`expense_item[metadata][${nestedKey}]`, nestedValue)
        })
        return
      }

      formData.append(`expense_item[${key}]`, value)
    })

    formData.append('expense_item[receipt]', payload.receipt)
    return formData
  }

  return jsonBody({ expense_item: expenseItem })
}

function buildAiMessageBody(payload) {
  const message = {
    content: payload.content || '',
  }

  const attachments = Array.isArray(payload.attachments) ? payload.attachments.filter((entry) => entry instanceof File) : []
  if (attachments.length) {
    const formData = new FormData()
    formData.append('message[content]', message.content)
    attachments.forEach((file) => {
      formData.append('message[attachments][]', file)
    })
    return formData
  }

  return jsonBody({ message })
}

export const api = {
  usesMocks: USE_MOCKS,
  getCurrentUser() {
    return safeRequest('/auth/me', { method: 'GET' }, 'getCurrentUser', {})
  },
  updateProfile(payload) {
    return safeRequest('/auth/profile', { method: 'PATCH', body: buildProfileBody(payload) }, 'updateProfile', payload)
  },
  async loginWithGoogle(payload) {
    return safeRequest(
      '/auth/google',
      {
        method: 'POST',
        body: jsonBody({
          id_token: payload.idToken,
          email: payload.email,
          name: payload.name,
          identifier: payload.identifier,
          avatar_url: payload.avatarUrl,
        }),
      },
      'loginWithGoogle',
      payload,
    )
  },
  logout() {
    return safeRequest('/auth/logout', { method: 'DELETE' }, 'logout', {})
  },
  listLedgers() {
    return safeRequest('/ledgers', { method: 'GET' }, 'listLedgers', {})
  },
  createLedger(payload) {
    return safeRequest('/ledgers', { method: 'POST', body: jsonBody({ ledger: payload }) }, 'createLedger', payload)
  },
  updateLedger(ledgerId, payload) {
    return safeRequest(`/ledgers/${ledgerId}`, { method: 'PATCH', body: jsonBody({ ledger: payload }) }, 'updateLedger', { ledgerId, ...payload })
  },
  validateLedgerName(params = {}) {
    const searchParams = new URLSearchParams()
    if (params.name) searchParams.set('name', params.name)
    if (params.exclude_id) searchParams.set('exclude_id', String(params.exclude_id))
    return safeRequest(`/ledgers/validate_name?${searchParams.toString()}`, { method: 'GET' }, 'validateLedgerName', params)
  },
  deleteLedger(ledgerId) {
    return safeRequest(`/ledgers/${ledgerId}`, { method: 'DELETE' }, 'deleteLedger', { ledgerId })
  },
  setDefaultLedger(ledgerId) {
    return safeRequest(`/ledgers/${ledgerId}/default`, { method: 'POST' }, 'setDefaultLedger', { ledgerId })
  },
  listLedgerMembers(ledgerId) {
    return safeRequest(ledgerPath(ledgerId, '/members'), { method: 'GET' }, 'listLedgerMembers', { ledgerId })
  },
  addLedgerMember(ledgerId, payload) {
    return safeRequest(ledgerPath(ledgerId, '/members'), { method: 'POST', body: jsonBody({ member: payload }) }, 'addLedgerMember', { ledgerId, ...payload })
  },
  lookupUserByEmail(email) {
    return safeRequest(`/users/lookup?email=${encodeURIComponent(email)}`, { method: 'GET' }, 'lookupUserByEmail', { email })
  },
  removeLedgerMember(ledgerId, userId) {
    return safeRequest(ledgerPath(ledgerId, `/members/${userId}`), { method: 'DELETE' }, 'removeLedgerMember', { ledgerId, userId })
  },
  async listCategories(ledgerId) {
    const response = await safeRequest(ledgerPath(ledgerId, '/expense_categories'), { method: 'GET' }, 'listCategories', { ledgerId })
    return response?.categories || []
  },
  async createCategory(ledgerId, payload) {
    const response = await safeRequest(
      ledgerPath(ledgerId, '/expense_categories'),
      { method: 'POST', body: jsonBody({ expense_category: payload }) },
      'createCategory',
      { ledgerId, ...payload },
    )
    return response?.category
  },
  async updateCategory(ledgerId, id, payload) {
    const response = await safeRequest(
      ledgerPath(ledgerId, `/expense_categories/${id}`),
      { method: 'PATCH', body: jsonBody({ expense_category: payload }) },
      'updateCategory',
      { ledgerId, id, ...payload },
    )
    return response?.category
  },
  deleteCategory(ledgerId, id) {
    return safeRequest(ledgerPath(ledgerId, `/expense_categories/${id}`), { method: 'DELETE' }, 'deleteCategory', { ledgerId, id })
  },
  async listCollections(ledgerId) {
    const response = await safeRequest(ledgerPath(ledgerId, '/expense_collections'), { method: 'GET' }, 'listCollections', { ledgerId })
    return response?.collections || []
  },
  async getCollection(ledgerId, id) {
    const response = await safeRequest(
      ledgerPath(ledgerId, `/expense_collections/${id}`),
      { method: 'GET' },
      'getCollection',
      { ledgerId, id },
    )
    return response?.collection
  },
  async createCollection(ledgerId, payload) {
    const response = await safeRequest(
      ledgerPath(ledgerId, '/expense_collections'),
      { method: 'POST', body: jsonBody({ expense_collection: payload }) },
      'createCollection',
      { ledgerId, ...payload },
    )
    return response?.collection
  },
  async updateCollection(ledgerId, id, payload) {
    const response = await safeRequest(
      ledgerPath(ledgerId, `/expense_collections/${id}`),
      { method: 'PATCH', body: jsonBody({ expense_collection: payload }) },
      'updateCollection',
      { ledgerId, id, ...payload },
    )
    return response?.collection
  },
  deleteCollection(ledgerId, id) {
    return safeRequest(ledgerPath(ledgerId, `/expense_collections/${id}`), { method: 'DELETE' }, 'deleteCollection', { ledgerId, id })
  },
  async listItems(ledgerId) {
    const response = await safeRequest(ledgerPath(ledgerId, '/expense_items'), { method: 'GET' }, 'listItems', { ledgerId })
    return response?.expense_items || []
  },
  async getItem(ledgerId, id) {
    const response = await safeRequest(
      ledgerPath(ledgerId, `/expense_items/${id}`),
      { method: 'GET' },
      'getItem',
      { ledgerId, id },
    )
    return response?.expense_item
  },
  async getMerchantSuggestions(ledgerId, params = {}) {
    const searchParams = new URLSearchParams()
    if (params.expense_category_id) searchParams.set('expense_category_id', String(params.expense_category_id))
    if (params.query) searchParams.set('query', params.query)
    const query = searchParams.toString()
    const response = await safeRequest(
      ledgerPath(ledgerId, `/expense_items/merchant_suggestions${query ? `?${query}` : ''}`),
      { method: 'GET' },
      'getMerchantSuggestions',
      { ledgerId, ...params },
    )
    return response?.merchants || []
  },
  async createItem(ledgerId, payload) {
    const response = await safeRequest(
      ledgerPath(ledgerId, '/expense_items'),
      { method: 'POST', body: buildExpenseItemBody(payload) },
      'createItem',
      { ledgerId, ...payload },
    )
    return response?.expense_item
  },
  async updateItem(ledgerId, id, payload) {
    const response = await safeRequest(
      ledgerPath(ledgerId, `/expense_items/${id}`),
      { method: 'PATCH', body: buildExpenseItemBody(payload) },
      'updateItem',
      { ledgerId, id, ...payload },
    )
    return response?.expense_item
  },
  deleteItem(ledgerId, id) {
    return safeRequest(ledgerPath(ledgerId, `/expense_items/${id}`), { method: 'DELETE' }, 'deleteItem', { ledgerId, id })
  },
  async listAiThreads(ledgerId) {
    const response = await safeRequest(ledgerPath(ledgerId, '/ai_threads'), { method: 'GET' }, 'listAiThreads', { ledgerId })
    return response?.ai_threads || []
  },
  async createAiThread(ledgerId, payload = {}) {
    return safeRequest(
      ledgerPath(ledgerId, '/ai_threads'),
      { method: 'POST', body: jsonBody(payload) },
      'createAiThread',
      { ledgerId, ...payload },
    )
  },
  async getAiThread(ledgerId, id) {
    return safeRequest(
      ledgerPath(ledgerId, `/ai_threads/${id}`),
      { method: 'GET' },
      'getAiThread',
      { ledgerId, id },
    )
  },
  async sendAiMessage(ledgerId, threadId, payload) {
    return safeRequest(
      ledgerPath(ledgerId, `/ai_threads/${threadId}/messages`),
      { method: 'POST', body: buildAiMessageBody(payload) },
      'sendAiMessage',
      { ledgerId, threadId, ...payload },
    )
  },
  async confirmAiDraft(ledgerId, threadId) {
    return safeRequest(
      ledgerPath(ledgerId, `/ai_threads/${threadId}/confirm`),
      { method: 'POST' },
      'confirmAiDraft',
      { ledgerId, threadId },
    )
  },
  async discardAiThread(ledgerId, threadId) {
    return safeRequest(
      ledgerPath(ledgerId, `/ai_threads/${threadId}/discard`),
      { method: 'POST' },
      'discardAiThread',
      { ledgerId, threadId },
    )
  },
  async linkAiDraftExpense(ledgerId, threadId, expenseItemId) {
    return safeRequest(
      ledgerPath(ledgerId, `/ai_threads/${threadId}/link_expense`),
      { method: 'POST', body: jsonBody({ draft: { expense_item_id: expenseItemId } }) },
      'linkAiDraftExpense',
      { ledgerId, threadId, expenseItemId },
    )
  },
  getMonthlySummary(ledgerId, month) {
    const query = month ? `?month=${encodeURIComponent(month)}` : ''
    return safeRequest(ledgerPath(ledgerId, `/summary/monthly${query}`), { method: 'GET' }, 'getMonthlySummary', { ledgerId, month })
  },
  getCombinedList(ledgerId, params = {}) {
    const searchParams = new URLSearchParams()

    if (params.page) searchParams.set('page', String(params.page))
    if (params.per_page) searchParams.set('per_page', String(params.per_page))
    if (params.sort) searchParams.set('sort', params.sort)
    if (params.search) searchParams.set('search', params.search)
    if (params.view_mode) searchParams.set('view_mode', params.view_mode)

    const query = searchParams.toString()
    return safeRequest(
      ledgerPath(ledgerId, `/expenses/combined_list${query ? `?${query}` : ''}`),
      { method: 'GET' },
      'getCombinedList',
      { ledgerId, ...params },
    )
  },
  getAnalyticsSummaryOverview(ledgerId, params = {}) {
    const searchParams = new URLSearchParams()
    Object.entries(params).forEach(([key, value]) => {
      if (value !== null && value !== undefined && value !== '') {
        searchParams.set(key, String(value))
      }
    })

    const query = searchParams.toString()
    return safeRequest(
      ledgerPath(ledgerId, `/analytics/summary_overview${query ? `?${query}` : ''}`),
      { method: 'GET' },
      'getAnalyticsSummaryOverview',
      { ledgerId, ...params },
    )
  },
  getAnalyticsSpendingTrend(ledgerId, params = {}) {
    const searchParams = new URLSearchParams()
    Object.entries(params).forEach(([key, value]) => {
      if (value !== null && value !== undefined && value !== '') {
        searchParams.set(key, String(value))
      }
    })

    const query = searchParams.toString()
    return safeRequest(
      ledgerPath(ledgerId, `/analytics/spending_trend${query ? `?${query}` : ''}`),
      { method: 'GET' },
      'getAnalyticsSpendingTrend',
      { ledgerId, ...params },
    )
  },
  getAnalyticsCategoryBreakdown(ledgerId, params = {}) {
    const searchParams = new URLSearchParams()
    Object.entries(params).forEach(([key, value]) => {
      if (value !== null && value !== undefined && value !== '') {
        searchParams.set(key, String(value))
      }
    })

    const query = searchParams.toString()
    return safeRequest(
      ledgerPath(ledgerId, `/analytics/category_breakdown${query ? `?${query}` : ''}`),
      { method: 'GET' },
      'getAnalyticsCategoryBreakdown',
      { ledgerId, ...params },
    )
  },
  getAnalyticsFilters(ledgerId) {
    return safeRequest(
      ledgerPath(ledgerId, '/analytics/filters'),
      { method: 'GET' },
      'getAnalyticsFilters',
      { ledgerId },
    )
  },
}
