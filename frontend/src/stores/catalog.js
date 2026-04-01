import { defineStore } from 'pinia'

import { api } from '../services/api'
import { useAuthStore } from './auth'

export const useCatalogStore = defineStore('catalog', {
  state: () => ({
    categories: [],
    collections: [],
    status: 'idle',
    error: null,
  }),
  getters: {
    categoryOptions: (state) =>
      state.categories.map((category) => ({
        value: category.id,
        label: category.name,
        icon: category.icon,
      })),
    collectionOptions: (state) =>
      state.collections.map((collection) => ({
        value: collection.id,
        label: collection.name,
        meta: collection.category?.name || 'Collection',
      })),
  },
  actions: {
    reset() {
      this.categories = []
      this.collections = []
      this.status = 'idle'
      this.error = null
    },
    async bootstrap() {
      const auth = useAuthStore()
      if (!auth.activeLedgerId) {
        this.reset()
        return
      }

      this.status = 'loading'
      this.error = null

      try {
        const [categories, collections] = await Promise.all([
          api.listCategories(auth.activeLedgerId),
          api.listCollections(auth.activeLedgerId),
        ])
        this.categories = categories
        this.collections = collections
      } catch (error) {
        this.error = error instanceof Error ? error.message : 'Failed to load catalog'
      } finally {
        this.status = 'ready'
      }
    },
    async createCategory(payload) {
      const auth = useAuthStore()
      const category = await api.createCategory(auth.activeLedgerId, payload)
      this.categories = [category, ...this.categories]
      return category
    },
    async createCollection(payload) {
      const auth = useAuthStore()
      const collection = await api.createCollection(auth.activeLedgerId, payload)
      this.collections = [collection, ...this.collections]
      return collection
    },
  },
})
