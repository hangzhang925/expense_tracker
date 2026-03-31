import { defineStore } from "pinia";
import { api } from "../services/api";

export const useCategoriesStore = defineStore("categories", {
  state: () => ({
    categories: [],
    collections: [],
    loaded: false
  }),
  actions: {
    async hydrate() {
      const [ categoryPayload, collectionPayload ] = await Promise.all([
        api.get("/expense_categories"),
        api.get("/expense_collections")
      ]);

      this.categories = categoryPayload.categories;
      this.collections = collectionPayload.collections;
      this.loaded = true;
    },
    async createCategory(category) {
      const payload = await api.post("/expense_categories", { expense_category: category });
      this.categories.push(payload.category);
      this.categories.sort((left, right) => left.name.localeCompare(right.name));
      return payload.category;
    },
    async createCollection(collection) {
      const payload = await api.post("/expense_collections", { expense_collection: collection });
      this.collections.unshift(payload.collection);
      return payload.collection;
    }
  }
});
