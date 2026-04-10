import { defineStore } from 'pinia'

import { api } from '../services/api'
import { useAuthStore } from './auth'

function sortCategories(categories) {
  return [...categories].sort((left, right) => {
    const leftRank = left.scope_kind === 'global' ? 0 : 1
    const rightRank = right.scope_kind === 'global' ? 0 : 1
    if (leftRank !== rightRank) return leftRank - rightRank
    return left.name.localeCompare(right.name)
  })
}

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
        scope_kind: category.scope_kind,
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
        this.categories = sortCategories(categories)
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
      this.categories = sortCategories([
        ...this.categories.filter((entry) => entry.id !== category.id),
        category,
      ])
      return category
    },
    async updateCategory(id, payload) {
      const auth = useAuthStore()
      const category = await api.updateCategory(auth.activeLedgerId, id, payload)
      this.categories = sortCategories([
        ...this.categories.filter((entry) => entry.id !== id),
        category,
      ])
      return category
    },
    async deleteCategory(id) {
      const auth = useAuthStore()
      await api.deleteCategory(auth.activeLedgerId, id)
      this.categories = this.categories.filter((entry) => entry.id !== id)
    },
    async createCollection(payload) {
      const auth = useAuthStore()
      const collection = await api.createCollection(auth.activeLedgerId, payload)
      this.collections = [collection, ...this.collections]
      return collection
    },
    async updateCollection(id, payload) {
      const auth = useAuthStore()
      const collection = await api.updateCollection(auth.activeLedgerId, id, payload)
      this.collections = [collection, ...this.collections.filter((entry) => entry.id !== id)]
      return collection
    },
    getCollectionById(id) {
      const auth = useAuthStore()
      return api.getCollection(auth.activeLedgerId, id)
    },
    getItemById(id) {
      const auth = useAuthStore()
      return api.getItem(auth.activeLedgerId, id)
    },
    createItem(payload) {
      const auth = useAuthStore()
      return api.createItem(auth.activeLedgerId, payload)
    },
    updateItem(id, payload) {
      const auth = useAuthStore()
      return api.updateItem(auth.activeLedgerId, id, payload)
    },
  },
})
