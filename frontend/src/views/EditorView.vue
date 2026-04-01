<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'

import IconGlyph from '../components/IconGlyph.vue'
import LedgerSwitcher from '../components/LedgerSwitcher.vue'
import { api } from '../services/api'
import { useAuthStore } from '../stores/auth'
import { useCatalogStore } from '../stores/catalog'
import { useRecordsStore } from '../stores/records'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const catalog = useCatalogStore()
const records = useRecordsStore()

const mode = ref(route.query.kind === 'collection' ? 'collection' : 'item')
const editingId = computed(() => (route.query.id ? Number(route.query.id) : null))
const isLoading = ref(false)
const isSaving = ref(false)
const statusMessage = ref('')
const errorMessage = ref('')
const receiptPreview = ref('')
const receiptName = ref('')
const receiptFile = ref(null)
const categoryForm = reactive({
  name: '',
  icon: 'tag',
})

const itemForm = reactive({
  name: '',
  amount: '',
  expense_date: new Date().toISOString().slice(0, 10),
  expense_category_id: '',
  expense_collection_id: '',
  notes: '',
})

const collectionForm = reactive({
  name: '',
  expense_category_id: '',
  start_date: new Date().toISOString().slice(0, 10),
  end_date: new Date().toISOString().slice(0, 10),
  total: '',
})

const isEditing = computed(() => Boolean(editingId.value))

function resetMessages() {
  statusMessage.value = ''
  errorMessage.value = ''
}

function applyMode(nextMode) {
  mode.value = nextMode === 'collection' ? 'collection' : 'item'
  receiptPreview.value = ''
  receiptName.value = ''
  receiptFile.value = null
  resetForm()
}

function changeMode(nextMode) {
  router.replace({
    name: 'editor',
    query: {
      kind: nextMode,
    },
  })
}

function resetForm() {
  Object.assign(itemForm, {
    name: '',
    amount: '',
    expense_date: new Date().toISOString().slice(0, 10),
    expense_category_id: catalog.categories[0]?.id || '',
    expense_collection_id: '',
    notes: '',
  })

  Object.assign(collectionForm, {
    name: '',
    expense_category_id: catalog.categories[0]?.id || '',
    start_date: new Date().toISOString().slice(0, 10),
    end_date: new Date().toISOString().slice(0, 10),
    total: '',
  })
}

async function loadExistingRecord() {
  if (!editingId.value || !auth.activeLedgerId) {
    resetForm()
    return
  }

  isLoading.value = true

  try {
    if (mode.value === 'collection') {
      const collections = await api.listCollections(auth.activeLedgerId)
      const record = collections.find((entry) => entry.id === editingId.value)
      if (record) {
        Object.assign(collectionForm, {
          name: record.name || '',
          expense_category_id: record.expense_category_id || record.category?.id || '',
          start_date: record.start_date || new Date().toISOString().slice(0, 10),
          end_date: record.end_date || new Date().toISOString().slice(0, 10),
          total: record.total || '0.00',
        })
      }
    } else {
      const items = await api.listItems(auth.activeLedgerId)
      const record = items.find((entry) => entry.id === editingId.value)
      if (record) {
        Object.assign(itemForm, {
          name: record.name || '',
          amount: record.amount || '',
          expense_date: record.expense_date || new Date().toISOString().slice(0, 10),
          expense_category_id: record.expense_category_id || record.category?.id || '',
          expense_collection_id: record.expense_collection_id || '',
          notes: record.notes || '',
        })
        receiptPreview.value = record.receipt_urls?.[0] || ''
        receiptName.value = record.metadata?.receipt_name || ''
      }
    }
  } finally {
    isLoading.value = false
  }
}

async function saveCategory() {
  if (!categoryForm.name.trim()) {
    return
  }

  await catalog.createCategory({ ...categoryForm })
  categoryForm.name = ''
  categoryForm.icon = 'tag'
  statusMessage.value = 'Category created.'
}

function onReceiptChange(event) {
  const file = event.target.files?.[0]
  if (!file) {
    receiptPreview.value = ''
    receiptName.value = ''
    receiptFile.value = null
    return
  }

  receiptFile.value = file
  receiptName.value = file.name
  receiptPreview.value = URL.createObjectURL(file)
}

async function submit() {
  resetMessages()
  isSaving.value = true

  try {
    if (mode.value === 'collection') {
      const payload = {
        name: collectionForm.name,
        expense_category_id: Number(collectionForm.expense_category_id),
        start_date: collectionForm.start_date,
        end_date: collectionForm.end_date,
        total: Number(collectionForm.total || 0),
      }

      if (isEditing.value) {
        await api.updateCollection(auth.activeLedgerId, editingId.value, payload)
      } else {
        await api.createCollection(auth.activeLedgerId, payload)
      }
    } else {
      const payload = {
        name: itemForm.name,
        amount: Number(itemForm.amount),
        expense_date: itemForm.expense_date,
        notes: itemForm.notes,
        expense_category_id: Number(itemForm.expense_category_id),
        expense_collection_id: itemForm.expense_collection_id ? Number(itemForm.expense_collection_id) : null,
        receipt: receiptFile.value,
        metadata: receiptName.value ? { receipt_name: receiptName.value } : {},
      }

      if (isEditing.value) {
        await api.updateItem(auth.activeLedgerId, editingId.value, payload)
      } else {
        await api.createItem(auth.activeLedgerId, payload)
      }
    }

    await Promise.all([catalog.bootstrap(), records.bootstrap()])
    statusMessage.value = 'Saved successfully.'
    router.push({ name: 'summary' })
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Unable to save record'
  } finally {
    isSaving.value = false
  }
}

async function handleLedgerChange(ledgerId) {
  auth.setActiveLedger(ledgerId)
  catalog.reset()
  records.reset()
  await Promise.all([catalog.bootstrap(), records.bootstrap()])
  resetForm()
  if (editingId.value) {
    await loadExistingRecord()
  }
}

async function handleSetDefault() {
  if (!auth.activeLedgerId) {
    return
  }

  await auth.setDefaultLedger(auth.activeLedgerId)
}

watch(
  () => route.query.kind,
  (value) => {
    applyMode(value)
    loadExistingRecord()
  },
)

watch(
  () => route.query.id,
  () => {
    loadExistingRecord()
  },
)

onMounted(async () => {
  if (!catalog.categories.length || !catalog.collections.length) {
    await catalog.bootstrap()
  }

  resetForm()
  if (editingId.value) {
    await loadExistingRecord()
  }
})
</script>

<template>
  <div class="page-stack">
    <section class="surface page-section">
      <div class="section-head">
        <div>
          <h2>Editor</h2>
          <p>{{ auth.activeLedger?.name || 'No ledger selected' }}</p>
        </div>
        <span class="status-pill"><span class="status-dot"></span>{{ auth.displayName }}</span>
      </div>

      <LedgerSwitcher
        v-if="auth.ledgers.length"
        :ledgers="auth.ledgers"
        :active-ledger-id="auth.activeLedgerId"
        :can-set-default="true"
        @select-ledger="handleLedgerChange"
        @set-default="handleSetDefault"
      />

      <div class="segmented">
        <button class="segmented__button" :class="{ 'is-active': mode === 'item' }" type="button" @click="changeMode('item')">
          Expense item
        </button>
        <button class="segmented__button" :class="{ 'is-active': mode === 'collection' }" type="button" @click="changeMode('collection')">
          Collection
        </button>
      </div>
    </section>

    <section class="surface page-section">
      <div class="section-head">
        <div>
          <h3>{{ mode === 'item' ? 'New expense item' : 'New collection' }}</h3>
          <p>{{ mode === 'item' ? 'Amount is the primary field.' : 'Collections group related items under one record.' }}</p>
        </div>
      </div>

      <div v-if="isLoading" class="state-card">
        <h3>Loading record</h3>
        <p>Fetching the existing data so the editor can continue where you left off.</p>
      </div>

      <form v-else class="form-grid" @submit.prevent="submit">
        <template v-if="mode === 'item'">
          <div class="form-grid form-grid--two">
            <label class="field">
              <span class="field__label">Amount</span>
              <input v-model="itemForm.amount" class="input" type="number" name="amount" min="0" step="0.01" inputmode="decimal" placeholder="24.50" />
            </label>

            <label class="field">
              <span class="field__label">Date</span>
              <input v-model="itemForm.expense_date" class="input" type="date" name="expense_date" />
            </label>
          </div>

          <label class="field">
            <span class="field__label">Title</span>
            <input v-model="itemForm.name" class="input" type="text" name="title" placeholder="Lunch, hotel, taxi..." />
          </label>

          <div class="form-grid form-grid--two">
            <label class="field">
              <span class="field__label">Category</span>
              <select v-model="itemForm.expense_category_id" class="select" name="expense_category_id">
                <option v-for="category in catalog.categories" :key="category.id" :value="category.id">{{ category.name }}</option>
              </select>
            </label>

            <label class="field">
              <span class="field__label">Collection</span>
              <select v-model="itemForm.expense_collection_id" class="select" name="expense_collection_id">
                <option value="">Standalone</option>
                <option v-for="collection in catalog.collections" :key="collection.id" :value="collection.id">
                  {{ collection.name }}
                </option>
              </select>
            </label>
          </div>

          <label class="field">
            <span class="field__label">Notes</span>
            <textarea v-model="itemForm.notes" class="textarea" name="notes" placeholder="Add a quick reminder or receipt detail"></textarea>
          </label>

          <div class="attachment-panel">
            <div class="field">
              <span class="field__label">Receipt image</span>
              <input class="input" type="file" name="receipt" accept="image/*" @change="onReceiptChange" />
            </div>

            <div v-if="receiptPreview" class="attachment-panel__preview">
              <img :src="receiptPreview" alt="Receipt preview" />
              <span class="field__hint">{{ receiptName || 'Receipt preview ready' }}</span>
            </div>
          </div>
        </template>

        <template v-else>
          <label class="field">
            <span class="field__label">Collection name</span>
            <input v-model="collectionForm.name" class="input" type="text" name="collection_name" placeholder="Trip, project, event..." />
          </label>

          <div class="form-grid form-grid--two">
            <label class="field">
              <span class="field__label">Category</span>
              <select v-model="collectionForm.expense_category_id" class="select" name="collection_expense_category_id">
                <option v-for="category in catalog.categories" :key="category.id" :value="category.id">{{ category.name }}</option>
              </select>
            </label>

            <label class="field">
              <span class="field__label">Total</span>
              <input v-model="collectionForm.total" class="input" type="number" name="collection_total" min="0" step="0.01" inputmode="decimal" placeholder="0.00" />
            </label>
          </div>

          <div class="form-grid form-grid--two">
            <label class="field">
              <span class="field__label">Start date</span>
              <input v-model="collectionForm.start_date" class="input" type="date" name="collection_start_date" />
            </label>

            <label class="field">
              <span class="field__label">End date</span>
              <input v-model="collectionForm.end_date" class="input" type="date" name="collection_end_date" />
            </label>
          </div>
        </template>

        <div class="inline-actions">
          <button class="button" type="submit" :disabled="isSaving">
            <IconGlyph name="spark" :size="18" />
            {{ isSaving ? 'Saving...' : 'Save record' }}
          </button>
          <RouterLink class="button-secondary" :to="{ name: 'summary' }">Cancel</RouterLink>
        </div>

        <p v-if="errorMessage" class="field__hint" style="color: var(--danger)">{{ errorMessage }}</p>
        <p v-if="statusMessage" class="field__hint" style="color: var(--success)">{{ statusMessage }}</p>
      </form>
    </section>

    <section class="surface page-section">
      <div class="section-head">
        <div>
          <h3>Quick category manager</h3>
          <p>Add categories without leaving the editor.</p>
        </div>
      </div>

      <form class="demo-form" @submit.prevent="saveCategory">
        <div class="form-grid form-grid--two">
          <label class="field">
            <span class="field__label">Category name</span>
            <input v-model="categoryForm.name" class="input" type="text" name="category_name" placeholder="Coffee, Utilities..." />
          </label>

          <label class="field">
            <span class="field__label">Icon key</span>
            <input v-model="categoryForm.icon" class="input" type="text" name="category_icon" placeholder="tag" />
          </label>
        </div>

        <button class="button-secondary" type="submit">Create category</button>
      </form>
    </section>
  </div>
</template>
