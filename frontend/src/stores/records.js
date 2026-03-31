import { defineStore } from 'pinia'

import { api } from '../services/api'
import { cacheRead, cacheWrite } from '../services/idb'
import { monthKeyFromDate } from '../utils/format'

function summaryKey(month) {
  return `summary:${month}`
}

function listKey(params) {
  const query = new URLSearchParams({
    page: String(params.page || 1),
    per_page: String(params.per_page || 10),
    sort: params.sort || 'date_desc',
    search: params.search || '',
  })

  return `combined:${query.toString()}`
}

export const useRecordsStore = defineStore('records', {
  state: () => ({
    month: monthKeyFromDate(),
    summary: null,
    combinedList: {
      page: 1,
      has_next_page: false,
      items: [],
    },
    search: '',
    sort: 'date_desc',
    status: 'idle',
    error: null,
    summarySource: 'live',
    listSource: 'live',
  }),
  getters: {
    categoryBreakdown: (state) => state.summary?.categories || [],
  },
  actions: {
    async bootstrap() {
      await Promise.all([this.loadSummary(this.month), this.loadCombinedList({ page: 1 })])
    },
    async loadSummary(month = this.month, options = {}) {
      this.month = month
      this.status = 'loading'
      this.error = null

      const cacheId = summaryKey(month)

      try {
        const summary = await api.getMonthlySummary(month)
        this.summary = summary
        this.summarySource = 'live'
        await cacheWrite(cacheId, summary)
      } catch (error) {
        const cached = options.allowCache === false ? null : await cacheRead(cacheId)
        if (cached) {
          this.summary = cached
          this.summarySource = 'cache'
        } else {
          this.error = error instanceof Error ? error.message : 'Failed to load summary'
        }
      } finally {
        this.status = 'ready'
      }
    },
    async loadCombinedList(params = {}) {
      const request = {
        page: params.page || 1,
        per_page: params.per_page || 10,
        sort: params.sort || this.sort,
        search: params.search ?? this.search,
      }

      this.search = request.search
      this.sort = request.sort
      this.status = 'loading'
      this.error = null

      const cacheId = listKey(request)

      try {
        const result = await api.getCombinedList(request)
        this.combinedList = result
        this.listSource = 'live'
        await cacheWrite(cacheId, result)
      } catch (error) {
        const cached = await cacheRead(cacheId)
        if (cached) {
          this.combinedList = cached
          this.listSource = 'cache'
        } else {
          this.error = error instanceof Error ? error.message : 'Failed to load combined list'
        }
      } finally {
        this.status = 'ready'
      }
    },
  },
})
