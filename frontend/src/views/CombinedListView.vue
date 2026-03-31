<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'

import IconGlyph from '../components/IconGlyph.vue'
import RecordCard from '../components/RecordCard.vue'
import { api } from '../services/api'
import { useRecordsStore } from '../stores/records'

const route = useRoute()
const router = useRouter()
const records = useRecordsStore()

const searchDraft = ref(String(route.query.search || records.search || ''))
const sortDraft = ref(String(route.query.sort || records.sort || 'date_desc'))
const entries = ref([])
const page = ref(1)
const hasMore = ref(false)
const loading = ref(false)
const sentinel = ref(null)
let observer = null
const perPage = 8

const sourceBadge = computed(() => (records.listSource === 'cache' ? 'cached results' : 'live results'))

function applyRouteState() {
  searchDraft.value = String(route.query.search || '')
  sortDraft.value = String(route.query.sort || 'date_desc')
  refreshList()
}

async function refreshList() {
  loading.value = true
  page.value = 1
  entries.value = []

  await records.loadCombinedList({
    page: 1,
    per_page: perPage,
    search: searchDraft.value,
    sort: sortDraft.value,
  })

  entries.value = [...records.combinedList.items]
  hasMore.value = records.combinedList.has_next_page
  loading.value = false
}

async function loadMore() {
  if (loading.value || !hasMore.value) {
    return
  }

  loading.value = true
  const nextPage = page.value + 1
  const result = await api.getCombinedList({
    page: nextPage,
    per_page: perPage,
    search: searchDraft.value,
    sort: sortDraft.value,
  })

  page.value = nextPage
  entries.value = [...entries.value, ...result.items]
  hasMore.value = result.has_next_page
  loading.value = false
}

function submitSearch() {
  router.replace({
    name: 'combined',
    query: {
      ...(searchDraft.value ? { search: searchDraft.value } : {}),
      ...(sortDraft.value !== 'date_desc' ? { sort: sortDraft.value } : {}),
    },
  })
}

function clearSearch() {
  searchDraft.value = ''
  sortDraft.value = 'date_desc'
  submitSearch()
}

onMounted(async () => {
  await refreshList()
  await nextTick()

  if (sentinel.value && 'IntersectionObserver' in window) {
    observer = new IntersectionObserver(
      (intersectionEntries) => {
        if (intersectionEntries.some((entry) => entry.isIntersecting)) {
          loadMore()
        }
      },
      { rootMargin: '180px' },
    )
    observer.observe(sentinel.value)
  }
})

watch(
  () => route.query,
  () => {
    applyRouteState()
  },
)

watch(
  () => sortDraft.value,
  () => {
    submitSearch()
  },
)

onBeforeUnmount(() => {
  if (observer) {
    observer.disconnect()
  }
})
</script>

<template>
  <div class="page-stack">
    <section class="surface page-section">
      <div class="section-head">
        <div>
          <h2>Combined list</h2>
          <p>Collections and standalone items are normalized into one scrollable feed.</p>
        </div>
        <span class="status-pill">
          <span class="status-dot"></span>
          {{ sourceBadge }}
        </span>
      </div>

      <div class="tool-row">
        <label class="field" style="flex: 1 1 220px">
          <span class="field__label">Search</span>
          <input
            v-model="searchDraft"
            class="input"
            type="search"
            name="search"
            placeholder="Try Tokyo, lunch, travel..."
            @keyup.enter="submitSearch"
          />
        </label>

        <div class="tool-row__group">
          <button class="button-secondary" type="button" @click="submitSearch">
            <IconGlyph name="search" :size="18" />
            Search
          </button>
          <button class="button-secondary" type="button" @click="clearSearch">Reset</button>
        </div>
      </div>

      <div class="inline-actions" style="margin-top: 12px">
        <button class="segmented__button" :class="{ 'is-active': sortDraft === 'date_desc' }" type="button" @click="sortDraft = 'date_desc'">
          Recent
        </button>
        <button class="segmented__button" :class="{ 'is-active': sortDraft === 'amount_desc' }" type="button" @click="sortDraft = 'amount_desc'">
          Amount high
        </button>
        <button class="segmented__button" :class="{ 'is-active': sortDraft === 'amount_asc' }" type="button" @click="sortDraft = 'amount_asc'">
          Amount low
        </button>
        <button class="segmented__button" :class="{ 'is-active': sortDraft === 'date_asc' }" type="button" @click="sortDraft = 'date_asc'">
          Oldest
        </button>
      </div>
    </section>

    <section class="record-list">
      <RecordCard v-for="record in entries" :key="`${record.record_type}-${record.id}`" :record="record" />
    </section>

    <section v-if="!loading && !entries.length" class="state-card">
      <h3>No matching records</h3>
      <p>Try a different search term or create the first expense from the editor.</p>
    </section>

    <button v-if="hasMore" ref="sentinel" class="load-more" type="button" @click="loadMore">
      Load more records
    </button>

    <div v-else class="state-card">
      <h3>You are caught up</h3>
      <p>That is the end of the current feed page.</p>
    </div>
  </div>
</template>
