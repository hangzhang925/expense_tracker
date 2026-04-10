<script setup>
import { computed, onBeforeUnmount, onMounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'

import AppSelect from '../components/AppSelect.vue'
import IconGlyph from '../components/IconGlyph.vue'
import { api } from '../services/api'
import { useAiStore } from '../stores/ai'
import { useAuthStore } from '../stores/auth'
import { useCatalogStore } from '../stores/catalog'
import { useRecordsStore } from '../stores/records'
import { formatCurrency, localDateInputValue } from '../utils/format'

const BUILT_IN_ICON_NAMES = new Set([
  'utensils',
  'car',
  'plane',
  'bolt',
  'heart',
  'home',
  'gift',
  'wallet',
  'stroller',
  'gamepad',
  'pill',
  'paw',
  'tag',
])

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const ai = useAiStore()
const catalog = useCatalogStore()
const records = useRecordsStore()

const mode = ref(route.query.kind === 'collection' ? 'collection' : 'item')
const editingId = computed(() => (route.query.id ? Number(route.query.id) : null))
const aiThreadId = computed(() => (route.query.ai_thread_id ? Number(route.query.ai_thread_id) : null))
const seededCollectionId = computed(() => (route.query.collectionId ? Number(route.query.collectionId) : null))
const isLoading = ref(false)
const isSaving = ref(false)
const isDeletingCategory = ref(false)
const creatingCategory = ref(false)
const errorMessage = ref('')
const showCategoryCreator = ref(false)
const categoryEditorMode = ref('create')
const merchantSuggestions = ref([])
const merchantSuggestionsLoading = ref(false)

const categoryForm = reactive({
  name: '',
  icon: '',
})

const itemForm = reactive({
  merchant: '',
  amount: '',
  expense_date: localDateInputValue(),
  expense_category_id: '',
  expense_collection_id: '',
  notes: '',
})

const collectionForm = reactive({
  name: '',
  notes: '',
})

const isEditing = computed(() => Boolean(editingId.value))
const isItemMode = computed(() => mode.value === 'item')
const isAiDraftMode = computed(() => Boolean(aiThreadId.value) && !isEditing.value && isItemMode.value)
const screenEyebrow = computed(() => (isEditing.value ? 'Edit expense' : 'New expense'))
const screenTitle = computed(() => (isItemMode.value ? 'Quick entry' : 'Collection'))
const recentCollections = computed(() => {
  const top = catalog.collections.slice(0, 10)
  if (!itemForm.expense_collection_id) return top

  const selected = catalog.collections.find((entry) => entry.id === Number(itemForm.expense_collection_id))
  if (!selected || top.some((entry) => entry.id === selected.id)) return top

  return [selected, ...top].slice(0, 10)
})
const categoryTiles = computed(() => catalog.categories)
const selectedCategory = computed(() => catalog.categories.find((entry) => entry.id === Number(itemForm.expense_category_id)) || null)
const canDeleteCategory = computed(() => Boolean(selectedCategory.value?.scope_kind === 'custom'))
const canEditCategory = computed(() => Boolean(selectedCategory.value?.scope_kind === 'custom'))
const isEditingCategory = computed(() => categoryEditorMode.value === 'edit')
const displayAmount = computed(() => itemForm.amount)
const collectionOptions = computed(() => [
  { label: 'No collection', value: '' },
  ...recentCollections.value.map((collection) => ({
    label: collection.name,
    value: collection.id,
  })),
])

function resetMessages() {
  errorMessage.value = ''
}

function splitGraphemes(value) {
  const normalized = String(value || '').trim()
  if (!normalized) return []

  if (typeof Intl !== 'undefined' && typeof Intl.Segmenter === 'function') {
    return Array.from(new Intl.Segmenter(undefined, { granularity: 'grapheme' }).segment(normalized), (entry) => entry.segment)
  }

  return Array.from(normalized)
}

function normalizeCategoryIcon(value) {
  return splitGraphemes(value).join('')
}

function hasSingleIcon(value) {
  const normalized = String(value || '').trim()
  return BUILT_IN_ICON_NAMES.has(normalized) || splitGraphemes(normalized).length === 1
}

function isGlyphIcon(icon) {
  return BUILT_IN_ICON_NAMES.has(String(icon || ''))
}

function resetItemForm() {
  Object.assign(itemForm, {
    merchant: '',
    amount: '',
    expense_date: localDateInputValue(),
    expense_category_id: catalog.categories[0]?.id || '',
    expense_collection_id: seededCollectionId.value || '',
    notes: '',
  })
}

function resetCollectionForm() {
  Object.assign(collectionForm, {
    name: '',
    notes: '',
  })
}

function resetForms() {
  resetItemForm()
  resetCollectionForm()
}

function resetCategoryEditor() {
  Object.assign(categoryForm, {
    name: '',
    icon: '',
  })
  categoryEditorMode.value = 'create'
  showCategoryCreator.value = false
}

function switchMode(nextMode) {
  const query = { kind: nextMode }
  if (nextMode === 'item' && seededCollectionId.value) query.collectionId = seededCollectionId.value
  router.replace({ name: 'editor', query })
}

function applySeededCollection() {
  if (mode.value !== 'item' || isEditing.value || !seededCollectionId.value) return
  itemForm.expense_collection_id = seededCollectionId.value
}

function syncAmountFromRecord(value) {
  itemForm.amount = value ? String(value) : ''
}

function normalizeMerchantInput(value) {
  return String(value ?? '').trim()
}

function sanitizeAmount(value) {
  const digitsOnly = String(value || '').replace(/[^\d.]/g, '')
  const [integerPart = '', ...decimalParts] = digitsOnly.split('.')
  const safeInteger = integerPart.replace(/^0+(?=\d)/, '') || (digitsOnly.startsWith('.') ? '0' : integerPart)
  const safeDecimal = decimalParts.join('').slice(0, 2)

  if (digitsOnly.includes('.')) {
    return `${safeInteger || '0'}.${safeDecimal}`
  }

  return safeInteger
}

function handleAmountInput(event) {
  itemForm.amount = sanitizeAmount(event.target.value)
}

function normalizeAmountBlur() {
  if (!itemForm.amount) return
  itemForm.amount = itemForm.amount.endsWith('.') ? itemForm.amount.slice(0, -1) : itemForm.amount
}

function clearAmount() {
  itemForm.amount = ''
}

async function loadExistingRecord() {
  if (!editingId.value || !auth.activeLedgerId) {
    if (isAiDraftMode.value) {
      await ai.bootstrap()
      if (aiThreadId.value) {
        await ai.openThreadFromQuery(aiThreadId.value)
      }
      const draft = ai.draft
      resetForms()
      if (draft) {
        Object.assign(itemForm, {
          merchant: String(draft.merchant_name ?? ''),
          amount: draft.amount ? String(draft.amount) : '',
          expense_date: draft.expense_date || localDateInputValue(),
          expense_category_id: draft.expense_category_id || draft.category?.id || catalog.categories[0]?.id || '',
          expense_collection_id: '',
          notes: draft.notes || '',
        })
      } else {
        applySeededCollection()
      }
    } else {
      resetForms()
      applySeededCollection()
    }
    return
  }

  isLoading.value = true
  resetMessages()

  try {
    if (mode.value === 'collection') {
      const record = await catalog.getCollectionById(editingId.value)
      if (record) {
        Object.assign(collectionForm, {
          name: record.name || '',
          notes: record.notes || '',
        })
      }
    } else {
      const record = await catalog.getItemById(editingId.value)
      if (record) {
        Object.assign(itemForm, {
          merchant: String(record.merchant ?? ''),
          expense_date: record.expense_date || localDateInputValue(),
          expense_category_id: record.expense_category_id || record.category?.id || '',
          expense_collection_id: record.expense_collection_id || '',
          notes: record.notes || '',
        })
        syncAmountFromRecord(record.amount)
      }
    }
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Unable to load the editor'
  } finally {
    isLoading.value = false
  }
}

async function bootstrapCatalog() {
  if (!auth.activeLedgerId) return
  await catalog.bootstrap()
  if (!itemForm.expense_category_id && catalog.categories.length) {
    itemForm.expense_category_id = catalog.categories[0].id
  }
  applySeededCollection()
}

function openCreateCategory() {
  resetMessages()
  categoryEditorMode.value = 'create'
  showCategoryCreator.value = true
  Object.assign(categoryForm, {
    name: '',
    icon: '',
  })
}

function openEditCategory() {
  if (!selectedCategory.value || !canEditCategory.value) return

  resetMessages()
  categoryEditorMode.value = 'edit'
  showCategoryCreator.value = true
  Object.assign(categoryForm, {
    name: selectedCategory.value.name || '',
    icon: selectedCategory.value.icon || '',
  })
}

function selectCategory(categoryId) {
  const nextId = Number(categoryId)
  if (Number(itemForm.expense_category_id) === nextId) return

  itemForm.expense_category_id = nextId
  itemForm.merchant = ''
  clearMerchantSuggestions()
}

async function saveCategory() {
  if (!isEditingCategory.value && !categoryForm.name.trim()) {
    errorMessage.value = 'Category name is required'
    return
  }

  if (!hasSingleIcon(categoryForm.icon)) {
    errorMessage.value = 'Icon must be a single symbol or built-in icon name'
    return
  }

  creatingCategory.value = true
  resetMessages()

  try {
    const payload = {
      icon: normalizeCategoryIcon(categoryForm.icon),
    }
    const category = isEditingCategory.value
      ? await catalog.updateCategory(selectedCategory.value.id, payload)
      : await catalog.createCategory({
          name: categoryForm.name.trim(),
          ...payload,
        })
    itemForm.expense_category_id = category.id
    resetCategoryEditor()
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : isEditingCategory.value ? 'Unable to update category' : 'Unable to create category'
  } finally {
    creatingCategory.value = false
  }
}

async function deleteSelectedCategory() {
  if (!selectedCategory.value || !canDeleteCategory.value) return

  isDeletingCategory.value = true
  resetMessages()

  try {
    await catalog.deleteCategory(selectedCategory.value.id)
    itemForm.expense_category_id = catalog.categories[0]?.id || ''
    resetCategoryEditor()
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Unable to delete category'
  } finally {
    isDeletingCategory.value = false
  }
}

async function submit(options = {}) {
  if (!auth.activeLedgerId) return

  const { stayOnEditor = false } = options

  resetMessages()
  isSaving.value = true

  try {
    if (mode.value === 'collection') {
      const payload = {
        name: collectionForm.name,
        notes: collectionForm.notes,
      }
      const record = isEditing.value
        ? await catalog.updateCollection(editingId.value, payload)
        : await catalog.createCollection(payload)

      await Promise.all([catalog.bootstrap(), records.bootstrap()])
      await router.replace({ name: 'expense-detail', params: { recordType: 'collection', id: record.id } })
      return
    }

    const normalizedMerchant = normalizeMerchantInput(itemForm.merchant)

    const record = isEditing.value
      ? await catalog.updateItem(editingId.value, {
          merchant: normalizedMerchant,
          amount: Number(itemForm.amount),
          expense_date: itemForm.expense_date,
          notes: itemForm.notes,
          expense_category_id: Number(itemForm.expense_category_id),
          expense_collection_id: itemForm.expense_collection_id ? Number(itemForm.expense_collection_id) : null,
          metadata: {},
        })
      : await catalog.createItem({
          merchant: normalizedMerchant,
          amount: Number(itemForm.amount),
          expense_date: itemForm.expense_date,
          notes: itemForm.notes,
          expense_category_id: Number(itemForm.expense_category_id),
          expense_collection_id: itemForm.expense_collection_id ? Number(itemForm.expense_collection_id) : null,
          metadata: {},
        })

    await Promise.all([catalog.bootstrap(), records.bootstrap()])

    if (isAiDraftMode.value && aiThreadId.value && record?.id) {
      await ai.linkExpense(aiThreadId.value, record.id)
    }

    if (stayOnEditor && !isEditing.value) {
      resetItemForm()
      applySeededCollection()
      return
    }

    await router.replace({ name: 'expense-detail', params: { recordType: 'item', id: record.id } })
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Unable to create record'
  } finally {
    isSaving.value = false
  }
}

let merchantSuggestionTimer = null

function clearMerchantSuggestions() {
  merchantSuggestions.value = []
}

function selectMerchantSuggestion(merchant) {
  itemForm.merchant = merchant
  clearMerchantSuggestions()
}

async function fetchMerchantSuggestions() {
  if (!isItemMode.value || !auth.activeLedgerId || !itemForm.expense_category_id) {
    clearMerchantSuggestions()
    return
  }

  merchantSuggestionsLoading.value = true

  try {
    const suggestions = await api.getMerchantSuggestions(auth.activeLedgerId, {
      expense_category_id: Number(itemForm.expense_category_id),
      query: itemForm.merchant.trim(),
    })
    const normalizedMerchant = itemForm.merchant.trim().toLowerCase()
    merchantSuggestions.value = suggestions.filter((entry) => entry.merchant.toLowerCase() !== normalizedMerchant)
  } catch {
    clearMerchantSuggestions()
  } finally {
    merchantSuggestionsLoading.value = false
  }
}

function scheduleMerchantSuggestions() {
  if (merchantSuggestionTimer) clearTimeout(merchantSuggestionTimer)
  merchantSuggestionTimer = setTimeout(fetchMerchantSuggestions, 120)
}

watch(() => route.query.kind, async (value) => {
  mode.value = value === 'collection' ? 'collection' : 'item'
  resetMessages()
  resetCategoryEditor()
  if (!auth.activeLedgerId) return
  if (!catalog.categories.length || !catalog.collections.length) await bootstrapCatalog()
  await loadExistingRecord()
})

watch(() => route.query.id, loadExistingRecord)
watch(() => route.query.collectionId, applySeededCollection)
watch(() => route.query.ai_thread_id, loadExistingRecord)
watch(() => itemForm.expense_category_id, scheduleMerchantSuggestions)
watch(() => itemForm.merchant, scheduleMerchantSuggestions)

watch(() => auth.activeLedgerId, async () => {
  resetForms()
  resetCategoryEditor()
  if (!auth.activeLedgerId) return
  await bootstrapCatalog()
  await loadExistingRecord()
})

onMounted(async () => {
  await bootstrapCatalog()
  await loadExistingRecord()
})

onBeforeUnmount(() => {
  if (merchantSuggestionTimer) clearTimeout(merchantSuggestionTimer)
})
</script>

<template>
  <div class="editor-screen">
    <header class="editor-topbar">
      <button class="editor-topbar__icon" type="button" aria-label="Back to expense home" @click="aiThreadId ? router.push({ name: 'ai', query: { threadId: aiThreadId } }) : router.push({ name: 'expense' })">
        <IconGlyph name="back" :size="18" />
      </button>
      <div class="editor-topbar__copy">
        <p>{{ screenEyebrow }}</p>
        <strong>{{ screenTitle }}</strong>
      </div>
      <div class="editor-topbar__spacer"></div>
    </header>

    <main class="editor-shell">
      <section class="editor-card editor-card--compact">
        <div class="mode-switch">
          <button class="mode-switch__button" :class="{ 'is-active': mode === 'item' }" type="button" @click="switchMode('item')">Expense</button>
          <button class="mode-switch__button" :class="{ 'is-active': mode === 'collection' }" type="button" @click="switchMode('collection')">Collection</button>
        </div>
      </section>

      <section class="editor-card editor-card--fields">
        <div v-if="isLoading" class="editor-state">
          <h3>Loading</h3>
          <p>Getting your latest data.</p>
        </div>

        <form v-else class="editor-form" @submit.prevent="submit()">
          <div class="editor-scroll">
            <template v-if="mode === 'item'">
              <section class="editor-panel category-zone">
                <div class="category-zone__header">
                  <span class="eyebrow">Category</span>
                  <div class="category-zone__actions">
                    <button class="category-action" type="button" aria-label="Add category" @click="openCreateCategory">+</button>
                    <button class="category-action category-action--edit" type="button" aria-label="Edit selected category icon" :disabled="!canEditCategory" @click="openEditCategory">
                      <IconGlyph name="editor" :size="14" />
                    </button>
                    <button class="category-action" type="button" aria-label="Delete selected category" :disabled="!canDeleteCategory || isDeletingCategory" @click="deleteSelectedCategory">-</button>
                  </div>
                </div>

                <div class="category-grid" role="list">
                  <button
                    v-for="category in categoryTiles"
                    :key="category.id"
                    class="category-tile"
                    :class="{ 'is-active': Number(itemForm.expense_category_id) === category.id }"
                    type="button"
                    @click="selectCategory(category.id)"
                  >
                    <span class="category-tile__icon">
                      <IconGlyph v-if="isGlyphIcon(category.icon)" :name="category.icon" :size="18" />
                      <span v-else>{{ category.icon || '+' }}</span>
                    </span>
                    <span class="category-tile__label">{{ category.name }}</span>
                  </button>
                </div>

                <div v-if="showCategoryCreator" class="category-creator">
                  <label class="mini-field">
                    <span>Name</span>
                    <input v-model="categoryForm.name" class="mini-input" type="text" placeholder="Custom" :disabled="isEditingCategory" />
                  </label>
                  <label class="mini-field mini-field--icon-input">
                    <span>Icon</span>
                    <input v-model="categoryForm.icon" class="mini-input mini-input--icon" type="text" placeholder="🧾" maxlength="8" />
                    <span class="mini-field__hint">Enter one icon or emoji only</span>
                  </label>
                  <button class="inline-save" type="button" :disabled="creatingCategory" @click="saveCategory">
                    {{ creatingCategory ? '...' : isEditingCategory ? 'Update' : 'Save' }}
                  </button>
                </div>
              </section>

              <section class="editor-panel">
                <div class="amount-panel__display">
                  <div class="amount-panel__header">
                    <span>{{ auth.activeLedger?.name || 'Ledger' }}</span>
                    <button v-if="itemForm.amount" class="amount-panel__clear" type="button" @click="clearAmount">Clear</button>
                  </div>
                  <strong>{{ formatCurrency(displayAmount) }}</strong>
                  <label class="amount-panel__field">
                    <span>Amount</span>
                    <input
                      :value="itemForm.amount"
                      class="amount-panel__input"
                      type="text"
                      inputmode="decimal"
                      pattern="[0-9]*[.]?[0-9]{0,2}"
                      placeholder="0.00"
                      autocomplete="off"
                      enterkeyhint="done"
                      @input="handleAmountInput"
                      @blur="normalizeAmountBlur"
                    />
                  </label>
                </div>
              </section>

              <section class="editor-panel compact-grid compact-grid--two">
                <label class="mini-field">
                  <span>Merchant</span>
                  <div class="merchant-field">
                    <input v-model="itemForm.merchant" class="mini-input" type="text" placeholder="Costco" enterkeyhint="next" autocomplete="off" />
                    <div v-if="merchantSuggestions.length" class="merchant-suggestions" role="listbox" aria-label="Merchant suggestions">
                      <button
                        v-for="entry in merchantSuggestions"
                        :key="entry.merchant"
                        class="merchant-suggestion"
                        type="button"
                        @click="selectMerchantSuggestion(entry.merchant)"
                      >
                        <strong>{{ entry.merchant }}</strong>
                        <span>{{ entry.usage_count }}x recently</span>
                      </button>
                    </div>
                    <p v-else-if="merchantSuggestionsLoading && itemForm.merchant" class="merchant-hint">Looking up recent merchants...</p>
                  </div>
                </label>

                <label class="mini-field">
                  <span>Date</span>
                  <input v-model="itemForm.expense_date" class="mini-input" type="date" />
                </label>
              </section>

              <section class="editor-panel compact-grid compact-grid--two">
                <label class="mini-field">
                  <span>Note</span>
                  <input v-model="itemForm.notes" class="mini-input" type="text" placeholder="Optional" enterkeyhint="done" />
                </label>

                <label class="mini-field">
                  <span>Ledger group</span>
                  <AppSelect v-model="itemForm.expense_collection_id" :options="collectionOptions" placeholder="No collection" variant="compact" />
                </label>
              </section>
            </template>

            <section v-else class="editor-panel">
              <label class="mini-field">
                <span>Collection name</span>
                <input v-model="collectionForm.name" class="mini-input mini-input--hero" type="text" placeholder="Weekend trip" />
              </label>

              <label class="mini-field mini-field--spacious">
                <span>Note</span>
                <textarea
                  v-model="collectionForm.notes"
                  class="mini-input mini-input--textarea"
                  rows="4"
                  placeholder="Optional details for this collection"
                ></textarea>
              </label>
            </section>

            <p v-if="errorMessage" class="editor-error">{{ errorMessage }}</p>
          </div>

          <div v-if="mode === 'item'" class="editor-dock editor-dock--actions">
            <button class="editor-action editor-action--primary" type="submit" :disabled="isSaving">
              {{ isSaving ? 'Creating' : isEditing ? 'Update expense' : 'Create expense' }}
            </button>
          </div>

          <div v-else class="editor-dock editor-dock--collection">
            <button class="collection-submit collection-submit--full" type="submit" :disabled="isSaving">{{ isSaving ? 'Saving' : 'Done' }}</button>
          </div>
        </form>
      </section>
    </main>
  </div>
</template>

<style scoped>
.editor-screen {
  --editor-field-height: 52px;
  --editor-field-radius: 18px;
  --editor-field-padding-x: 16px;
  --editor-field-border: rgba(255, 255, 255, 0.08);
  --editor-field-surface: rgba(255, 255, 255, 0.045);
  --editor-field-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.03);
  min-height: 100%;
  display: flex;
  flex-direction: column;
  gap: 12px;
  padding:
    max(10px, env(safe-area-inset-top))
    14px
    calc(var(--tabbar-bottom-safe) + max(16px, env(safe-area-inset-bottom)));
  background:
    radial-gradient(circle at top, rgba(255, 198, 88, 0.16), transparent 28%),
    linear-gradient(180deg, #141518 0%, #0b0c0f 100%);
  color: #f7f4ef;
}

.editor-topbar {
  display: grid;
  grid-template-columns: 44px minmax(0, 1fr) 44px;
  gap: 10px;
  align-items: center;
}

.editor-topbar__icon {
  width: 44px;
  height: 44px;
  border: 0;
  border-radius: 50%;
  display: grid;
  place-items: center;
  color: inherit;
  background: rgba(255, 255, 255, 0.045);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.03);
}

.editor-topbar__copy {
  text-align: center;
}

.editor-topbar__copy p,
.eyebrow,
.mini-field span {
  margin: 0;
  color: rgba(255, 255, 255, 0.58);
  font-size: 0.7rem;
  font-weight: 700;
  letter-spacing: 0.08em;
  text-transform: uppercase;
}

.editor-topbar__copy strong {
  display: block;
  margin-top: 4px;
  font-size: 1rem;
  font-weight: 760;
  letter-spacing: -0.02em;
}

.editor-shell {
  display: grid;
  grid-template-rows: auto auto;
  gap: 10px;
}

.mini-field--spacious {
  margin-top: 16px;
}

.mini-input--textarea {
  min-height: 108px;
  resize: vertical;
  line-height: 1.5;
  padding-top: 14px;
}

.editor-card {
  border-radius: 26px;
  background: rgba(27, 28, 33, 0.98);
  border: 1px solid rgba(255, 255, 255, 0.06);
  box-shadow: 0 12px 30px rgba(0, 0, 0, 0.22);
}

.editor-card--compact {
  padding: 6px;
}

.editor-card--fields {
  overflow: clip;
}

.editor-form,
.editor-state {
  width: 100%;
}

.editor-form {
  display: flex;
  flex-direction: column;
  min-height: 100%;
}

.editor-scroll {
  display: grid;
  align-content: start;
  gap: 12px;
  padding: 14px 14px 20px;
}

.editor-panel {
  display: grid;
  gap: 10px;
}

.mode-switch {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 6px;
}

.mode-switch__button {
  min-height: 42px;
  border: 0;
  border-radius: 999px;
  background: rgba(255, 255, 255, 0.05);
  color: rgba(255, 255, 255, 0.62);
  font-size: 0.9rem;
  font-weight: 700;
}

.mode-switch__button.is-active {
  color: #141416;
  background: linear-gradient(180deg, #ffd45f 0%, #ffbf3a 100%);
}

.compact-grid {
  display: grid;
  gap: 10px;
}

.compact-grid--two {
  grid-template-columns: repeat(2, minmax(0, 1fr));
}

.mini-field {
  display: grid;
  gap: 6px;
}

.merchant-field {
  display: grid;
  gap: 6px;
}

.mini-input {
  width: 100%;
  min-height: var(--editor-field-height);
  padding: 0 var(--editor-field-padding-x);
  border-radius: var(--editor-field-radius);
  border: 1px solid var(--editor-field-border);
  background: var(--editor-field-surface);
  box-shadow: var(--editor-field-shadow);
  color: inherit;
  font-size: 0.96rem;
  line-height: 1.35;
  box-sizing: border-box;
  transition: border-color 160ms ease, box-shadow 160ms ease, background-color 160ms ease;
}

.mini-input::placeholder {
  color: rgba(255, 255, 255, 0.32);
}

.mini-input:focus {
  outline: 0;
  border-color: rgba(255, 208, 87, 0.34);
  box-shadow:
    0 0 0 4px rgba(255, 208, 87, 0.1),
    var(--editor-field-shadow);
  background: rgba(255, 255, 255, 0.06);
}

.mini-input[type='date'] {
  color-scheme: dark;
}

.mini-input[type='date']::-webkit-calendar-picker-indicator {
  opacity: 0.9;
  filter: invert(1);
}

.mini-input--hero {
  min-height: 60px;
  font-size: 1.08rem;
  font-weight: 700;
}

.category-zone {
  display: grid;
  gap: 10px;
}

.merchant-suggestions {
  display: grid;
  gap: 6px;
  padding: 8px;
  border-radius: 18px;
  background: rgba(17, 18, 21, 0.98);
  border: 1px solid rgba(255, 255, 255, 0.06);
}

.merchant-suggestion {
  width: 100%;
  border: 0;
  border-radius: 14px;
  padding: 10px 12px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  text-align: left;
  color: inherit;
  background: rgba(255, 255, 255, 0.04);
}

.merchant-suggestion strong {
  font-size: 0.88rem;
}

.merchant-suggestion span,
.merchant-hint {
  font-size: 0.72rem;
  color: rgba(255, 255, 255, 0.58);
}

.category-zone__header,
.category-zone__actions {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
}

.category-action,
.inline-save {
  min-width: 34px;
  height: 34px;
  padding: 0 12px;
  border: 0;
  border-radius: 999px;
  color: #ffd45f;
  background: rgba(255, 255, 255, 0.05);
}

.category-action--edit {
  display: grid;
  place-items: center;
  padding: 0;
}

.category-action:disabled {
  color: rgba(255, 255, 255, 0.26);
}

.category-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 8px;
  align-items: stretch;
}

.category-tile {
  min-height: 62px;
  padding: 8px 4px;
  border: 1px solid rgba(255, 255, 255, 0.06);
  border-radius: 16px;
  display: grid;
  align-content: center;
  justify-items: center;
  gap: 4px;
  color: inherit;
  background: rgba(255, 255, 255, 0.03);
}

.category-tile.is-active {
  border-color: rgba(255, 208, 103, 0.66);
  background: rgba(255, 208, 103, 0.12);
}

.category-tile__icon {
  min-height: 20px;
  display: grid;
  place-items: center;
  font-size: 1rem;
  line-height: 1;
}

.category-tile__label {
  font-size: 0.6rem;
  line-height: 1.05;
  text-align: center;
}

.category-creator {
  display: grid;
  grid-template-columns: minmax(0, 1fr);
  gap: 8px;
  align-items: end;
}

.mini-field--icon-input {
  gap: 8px;
}

.mini-input--icon {
  text-align: center;
  font-size: 1.25rem;
}

.mini-field__hint {
  color: rgba(255, 255, 255, 0.44);
  font-size: 0.72rem;
  letter-spacing: 0;
  text-transform: none;
}

.amount-panel__display {
  display: grid;
  gap: 12px;
  padding: 16px 18px 18px;
  border-radius: 24px;
  background:
    radial-gradient(circle at top right, rgba(255, 208, 87, 0.1), transparent 38%),
    rgba(255, 255, 255, 0.04);
  border: 1px solid rgba(255, 255, 255, 0.06);
}

.amount-panel__header {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 12px;
}

.amount-panel__display span {
  color: #ffb785;
  font-size: 0.78rem;
  font-weight: 700;
}

.amount-panel__display strong {
  display: block;
  margin-top: 6px;
  font-size: clamp(2.2rem, 9vw, 3rem);
  line-height: 1;
  letter-spacing: -0.05em;
}

.amount-panel__field {
  display: grid;
  gap: 8px;
}

.amount-panel__field span {
  color: rgba(255, 255, 255, 0.54);
  font-size: 0.7rem;
  letter-spacing: 0.08em;
  text-transform: uppercase;
}

.amount-panel__input {
  width: 100%;
  min-height: 60px;
  padding: 0 var(--editor-field-padding-x);
  border: 1px solid var(--editor-field-border);
  border-radius: var(--editor-field-radius);
  background: var(--editor-field-surface);
  box-shadow: var(--editor-field-shadow);
  color: inherit;
  font-size: 1.2rem;
  font-weight: 700;
  box-sizing: border-box;
}

.amount-panel__input::placeholder {
  color: rgba(255, 255, 255, 0.28);
}

.amount-panel__input:focus {
  outline: 0;
  border-color: rgba(255, 208, 87, 0.36);
  box-shadow: 0 0 0 4px rgba(255, 208, 87, 0.08);
}

.amount-panel__clear {
  border: 0;
  background: transparent;
  color: rgba(255, 255, 255, 0.58);
  font-size: 0.74rem;
  font-weight: 700;
}

.editor-dock {
  flex-shrink: 0;
  position: sticky;
  bottom: max(10px, env(safe-area-inset-bottom));
  z-index: 4;
  padding: 12px 14px 2px;
  background:
    linear-gradient(180deg, rgba(12, 13, 16, 0) 0%, rgba(12, 13, 16, 0.78) 18%, rgba(12, 13, 16, 0.96) 100%);
}

.editor-dock--actions {
  display: flex;
  justify-content: center;
  padding-bottom: max(10px, env(safe-area-inset-bottom));
}

.editor-dock--collection {
  display: flex;
  justify-content: center;
  padding-bottom: max(10px, env(safe-area-inset-bottom));
}

.editor-action,
.collection-submit {
  min-height: 64px;
  width: min(100%, 240px);
  border: 0;
  border-radius: 22px;
  font-size: 1.05rem;
  font-weight: 700;
  color: inherit;
}

.editor-action {
  background: rgba(255, 255, 255, 0.055);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.03);
}

.editor-action--secondary {
  font-size: 0.92rem;
  color: rgba(255, 255, 255, 0.82);
}

.editor-action--primary,
.collection-submit {
  color: #17120a;
  background: linear-gradient(180deg, #ffd45f 0%, #ffbf3a 100%);
  box-shadow: 0 12px 28px rgba(255, 191, 58, 0.18);
}

.collection-submit--full {
  width: 100%;
}

.editor-error {
  margin: 0;
  color: #ff9f8e;
  font-size: 0.8rem;
  font-weight: 700;
}

.editor-state {
  display: grid;
  place-content: center;
  gap: 8px;
  padding: 18px;
  text-align: center;
}

.editor-state h3,
.editor-state p {
  margin: 0;
}

@media (max-width: 380px) {
  .compact-grid--two,
  .category-creator {
    grid-template-columns: 1fr;
  }

  .category-grid {
    grid-template-columns: repeat(3, minmax(0, 1fr));
  }

  .editor-action,
  .collection-submit {
    min-height: 58px;
  }
}
</style>
