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

function buildExpenseItemBody(payload) {
  const expenseItem = {
    name: payload.name,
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

export const api = {
  usesMocks: USE_MOCKS,
  getCurrentUser() {
    return safeRequest('/auth/me', { method: 'GET' }, 'getCurrentUser', {})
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

    const query = searchParams.toString()
    return safeRequest(
      ledgerPath(ledgerId, `/expenses/combined_list${query ? `?${query}` : ''}`),
      { method: 'GET' },
      'getCombinedList',
      { ledgerId, ...params },
    )
  },
}
