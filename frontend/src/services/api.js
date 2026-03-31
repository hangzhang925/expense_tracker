import { mockApi } from './mockData'

const API_BASE_URL = import.meta.env.VITE_API_BASE_URL ?? ''
const USE_MOCKS = import.meta.env.VITE_USE_MOCKS === 'true'

function normalizeError(error) {
  return error instanceof Error ? error : new Error(String(error || 'Request failed'))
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
  async getCurrentUser() {
    const response = await safeRequest('/auth/me', { method: 'GET' }, 'getCurrentUser', {})
    return response?.user || null
  },
  async loginWithGoogle(payload) {
    const response = await safeRequest(
      '/auth/google',
      {
        method: 'POST',
        body: jsonBody({
          id_token: payload.idToken,
        }),
      },
      'loginWithGoogle',
      payload,
    )

    return response?.user || null
  },
  logout() {
    return safeRequest('/auth/logout', { method: 'DELETE' }, 'logout', {})
  },
  async listCategories() {
    const response = await safeRequest('/expense_categories', { method: 'GET' }, 'listCategories', {})
    return response?.categories || []
  },
  async createCategory(payload) {
    const response = await safeRequest(
      '/expense_categories',
      { method: 'POST', body: jsonBody({ expense_category: payload }) },
      'createCategory',
      payload,
    )
    return response?.category
  },
  async updateCategory(id, payload) {
    const response = await safeRequest(
      `/expense_categories/${id}`,
      { method: 'PATCH', body: jsonBody({ expense_category: payload }) },
      'updateCategory',
      { id, ...payload },
    )
    return response?.category
  },
  deleteCategory(id) {
    return safeRequest(`/expense_categories/${id}`, { method: 'DELETE' }, 'deleteCategory', { id })
  },
  async listCollections() {
    const response = await safeRequest('/expense_collections', { method: 'GET' }, 'listCollections', {})
    return response?.collections || []
  },
  async createCollection(payload) {
    const response = await safeRequest(
      '/expense_collections',
      { method: 'POST', body: jsonBody({ expense_collection: payload }) },
      'createCollection',
      payload,
    )
    return response?.collection
  },
  async updateCollection(id, payload) {
    const response = await safeRequest(
      `/expense_collections/${id}`,
      { method: 'PATCH', body: jsonBody({ expense_collection: payload }) },
      'updateCollection',
      { id, ...payload },
    )
    return response?.collection
  },
  deleteCollection(id) {
    return safeRequest(`/expense_collections/${id}`, { method: 'DELETE' }, 'deleteCollection', { id })
  },
  async listItems() {
    const response = await safeRequest('/expense_items', { method: 'GET' }, 'listItems', {})
    return response?.expense_items || []
  },
  async createItem(payload) {
    const response = await safeRequest(
      '/expense_items',
      { method: 'POST', body: buildExpenseItemBody(payload) },
      'createItem',
      payload,
    )
    return response?.expense_item
  },
  async updateItem(id, payload) {
    const response = await safeRequest(
      `/expense_items/${id}`,
      { method: 'PATCH', body: buildExpenseItemBody(payload) },
      'updateItem',
      { id, ...payload },
    )
    return response?.expense_item
  },
  deleteItem(id) {
    return safeRequest(`/expense_items/${id}`, { method: 'DELETE' }, 'deleteItem', { id })
  },
  getMonthlySummary(month) {
    const query = month ? `?month=${encodeURIComponent(month)}` : ''
    return safeRequest(`/summary/monthly${query}`, { method: 'GET' }, 'getMonthlySummary', { month })
  },
  getCombinedList(params = {}) {
    const searchParams = new URLSearchParams()

    if (params.page) searchParams.set('page', String(params.page))
    if (params.per_page) searchParams.set('per_page', String(params.per_page))
    if (params.sort) searchParams.set('sort', params.sort)
    if (params.search) searchParams.set('search', params.search)

    const query = searchParams.toString()
    return safeRequest(`/expenses/combined_list${query ? `?${query}` : ''}`, { method: 'GET' }, 'getCombinedList', params)
  },
}
