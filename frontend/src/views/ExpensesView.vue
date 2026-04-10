<template>
  <AppShell title="Combined feed" eyebrow="Records" @logout="logout">
    <section class="stack">
      <div class="toolbar-card">
        <label class="field">
          <span>Search</span>
          <input v-model="search" type="search" placeholder="Trip, lunch, coffee..." />
        </label>
        <label class="field">
          <span>Sort</span>
          <AppSelect
            v-model="sort"
            :options="[
              { label: 'Newest first', value: 'date_desc' },
              { label: 'Oldest first', value: 'date_asc' },
              { label: 'Highest amount', value: 'amount_desc' },
              { label: 'Lowest amount', value: 'amount_asc' }
            ]"
            placeholder="Sort records"
          />
        </label>
      </div>

      <div class="stack">
        <article
          v-for="record in items"
          :key="`${record.record_type}-${record.id}`"
          :class="record.record_type === 'collection' ? 'feed-card collection-card' : 'feed-card item-card'"
        >
          <div class="feed-card-topline">
            <span class="chip">{{ record.record_type === "collection" ? "Collection" : "Expense" }}</span>
            <span>{{ formatDate(record.date) }}</span>
          </div>
          <h3>{{ record.title }}</h3>
          <p class="muted-copy">{{ record.category.icon }} {{ record.category.name }}</p>
          <strong class="amount-pill">${{ record.amount }}</strong>
        </article>
      </div>

      <button v-if="hasNextPage" class="secondary-button" type="button" @click="loadFeed(page + 1)">Load more</button>
      <p v-if="offlineNotice" class="helper-card">{{ offlineNotice }}</p>
    </section>
  </AppShell>
</template>

<script setup>
import { computed, onMounted, ref, watch } from "vue";
import { useRoute, useRouter } from "vue-router";
import AppSelect from "../components/AppSelect.vue";
import AppShell from "../components/AppShell.vue";
import { useAuthStore } from "../stores/auth";
import { api } from "../services/api";
import { readCache, writeCache } from "../services/cache";

const auth = useAuthStore();
const route = useRoute();
const router = useRouter();
const items = ref([]);
const page = ref(1);
const hasNextPage = ref(false);
const search = ref("");
const sort = ref("date_desc");
const offlineNotice = ref("");
const categoryId = computed(() => route.query.categoryId || "");

onMounted(async () => {
  await auth.bootstrap();
  if (!auth.isAuthenticated) return router.replace("/login");
  search.value = route.query.search || "";
  await loadFeed(1);
});

watch([ search, sort, categoryId ], async () => {
  router.replace({
    query: {
      ...(search.value ? { search: search.value } : {}),
      ...(categoryId.value ? { categoryId: categoryId.value } : {})
    }
  });
  await loadFeed(1);
});

async function loadFeed(nextPage = 1) {
  const query = new URLSearchParams({
    page: String(nextPage),
    per_page: "12",
    sort: sort.value
  });
  if (search.value) query.set("search", search.value);
  if (categoryId.value) query.set("category_id", categoryId.value);

  try {
    const payload = await api.get(`/expenses/combined_list?${query.toString()}`);
    page.value = payload.page;
    hasNextPage.value = payload.has_next_page;
    items.value = nextPage === 1 ? payload.items : [ ...items.value, ...payload.items ];
    offlineNotice.value = "";
    await writeCache(`feed:${search.value}:${sort.value}:${categoryId.value}`, payload);
  } catch (_error) {
    const cached = await readCache(`feed:${search.value}:${sort.value}:${categoryId.value}`);
    if (cached?.value) {
      items.value = cached.value.items;
      hasNextPage.value = false;
      offlineNotice.value = "Showing cached feed results because the network is unavailable.";
    }
  }
}

function formatDate(value) {
  return new Date(`${value}T00:00:00`).toLocaleDateString(undefined, { month: "short", day: "numeric", year: "numeric" });
}

async function logout() {
  await auth.logout();
  router.replace("/login");
}
</script>
