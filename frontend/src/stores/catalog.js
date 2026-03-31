import { defineStore } from 'pinia'

import { api } from '../services/api'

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
    async bootstrap() {
      this.status = 'loading'
      this.error = null

      try {
        const [categories, collections] = await Promise.all([api.listCategories(), api.listCollections()])
        this.categories = categories
        this.collections = collections
      } catch (error) {
        this.error = error instanceof Error ? error.message : 'Failed to load catalog'
      } finally {
        this.status = 'ready'
      }
    },
    async createCategory(payload) {
      const category = await api.createCategory(payload)
      this.categories = [category, ...this.categories]
      return category
    },
    async createCollection(payload) {
      const collection = await api.createCollection(payload)
      this.collections = [collection, ...this.collections]
      return collection
    },
  },
})
