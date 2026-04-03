<script setup>
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'

import IconGlyph from '../components/IconGlyph.vue'
import { useAuthStore } from '../stores/auth'
import { useCatalogStore } from '../stores/catalog'
import { useRecordsStore } from '../stores/records'
import { formatCurrency, localDateInputValue } from '../utils/format'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const catalog = useCatalogStore()
const records = useRecordsStore()

const mode = ref(route.query.kind === 'collection' ? 'collection' : 'item')
const editingId = computed(() => (route.query.id ? Number(route.query.id) : null))
const seededCollectionId = computed(() => (route.query.collectionId ? Number(route.query.collectionId) : null))
const isLoading = ref(false)
const isSaving = ref(false)
const isDeletingCategory = ref(false)
const creatingCategory = ref(false)
const errorMessage = ref('')
const showCategoryCreator = ref(false)

const categoryForm = reactive({
  name: '',
  icon: '',
})

const itemForm = reactive({
  name: '',
  amount: '',
  expense_date: localDateInputValue(),
  expense_category_id: '',
  expense_collection_id: '',
  notes: '',
})

const collectionForm = reactive({
  name: '',
})

const isEditing = computed(() => Boolean(editingId.value))
const isItemMode = computed(() => mode.value === 'item')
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
const displayAmount = computed(() => itemForm.amount)

function resetMessages() {
  errorMessage.value = ''
}

function resetItemForm() {
  Object.assign(itemForm, {
    name: '',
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
  })
}

function resetForms() {
  resetItemForm()
  resetCollectionForm()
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

function appendAmount(key) {
  const current = itemForm.amount || ''
  if (key === '.') {
    if (!current) itemForm.amount = '0.'
    else if (!current.includes('.')) itemForm.amount = `${current}.`
    return
  }

  const [, decimalPart = ''] = current.split('.')
  if (current.includes('.') && decimalPart.length >= 2) return
  itemForm.amount = !current || current === '0' ? key : `${current}${key}`
}

function appendDoubleZero() {
  if (!itemForm.amount || itemForm.amount === '0') {
    itemForm.amount = '0'
    return
  }

  if (itemForm.amount.includes('.')) return
  itemForm.amount = `${itemForm.amount}00`
}

function backspaceAmount() {
  itemForm.amount = (itemForm.amount || '').slice(0, -1)
}

function clearAmount() {
  itemForm.amount = ''
}

async function loadExistingRecord() {
  if (!editingId.value || !auth.activeLedgerId) {
    resetForms()
    applySeededCollection()
    return
  }

  isLoading.value = true
  resetMessages()

  try {
    if (mode.value === 'collection') {
      const record = await catalog.getCollectionById(editingId.value)
      if (record) collectionForm.name = record.name || ''
    } else {
      const record = await catalog.getItemById(editingId.value)
      if (record) {
        Object.assign(itemForm, {
          name: record.name || '',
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

async function saveCategory() {
  if (!categoryForm.name.trim()) {
    errorMessage.value = 'Category name is required'
    return
  }

  creatingCategory.value = true
  resetMessages()

  try {
    const category = await catalog.createCategory({
      name: categoryForm.name.trim(),
      icon: categoryForm.icon.trim(),
    })
    itemForm.expense_category_id = category.id
    categoryForm.name = ''
    categoryForm.icon = ''
    showCategoryCreator.value = false
  } catch (error) {
    errorMessage.value = error instanceof Error ? error.message : 'Unable to create category'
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
      const record = isEditing.value
        ? await catalog.updateCollection(editingId.value, { name: collectionForm.name })
        : await catalog.createCollection({ name: collectionForm.name })

      await Promise.all([catalog.bootstrap(), records.bootstrap()])
      await router.replace({ name: 'expense-detail', params: { recordType: 'collection', id: record.id } })
      return
    }

    const record = isEditing.value
      ? await catalog.updateItem(editingId.value, {
          name: itemForm.name,
          amount: Number(itemForm.amount),
          expense_date: itemForm.expense_date,
          notes: itemForm.notes,
          expense_category_id: Number(itemForm.expense_category_id),
          expense_collection_id: itemForm.expense_collection_id ? Number(itemForm.expense_collection_id) : null,
          metadata: {},
        })
      : await catalog.createItem({
          name: itemForm.name,
          amount: Number(itemForm.amount),
          expense_date: itemForm.expense_date,
          notes: itemForm.notes,
          expense_category_id: Number(itemForm.expense_category_id),
          expense_collection_id: itemForm.expense_collection_id ? Number(itemForm.expense_collection_id) : null,
          metadata: {},
        })

    await Promise.all([catalog.bootstrap(), records.bootstrap()])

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

async function saveAndAddAnother() {
  await submit({ stayOnEditor: true })
}

watch(() => route.query.kind, async (value) => {
  mode.value = value === 'collection' ? 'collection' : 'item'
  resetMessages()
  if (!auth.activeLedgerId) return
  if (!catalog.categories.length || !catalog.collections.length) await bootstrapCatalog()
  await loadExistingRecord()
})

watch(() => route.query.id, loadExistingRecord)
watch(() => route.query.collectionId, applySeededCollection)

watch(() => auth.activeLedgerId, async () => {
  resetForms()
  if (!auth.activeLedgerId) return
  await bootstrapCatalog()
  await loadExistingRecord()
})

onMounted(async () => {
  await bootstrapCatalog()
  await loadExistingRecord()
})
</script>

<template>
  <div class="editor-screen">
    <header class="editor-topbar">
      <button class="editor-topbar__icon" type="button" aria-label="Back to expense home" @click="router.push({ name: 'expense' })">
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
              <section class="editor-panel">
                <div class="amount-panel__display">
                  <span>{{ auth.activeLedger?.name || 'Ledger' }}</span>
                  <strong>{{ formatCurrency(displayAmount) }}</strong>
                  <button v-if="itemForm.amount" class="amount-panel__clear" type="button" @click="clearAmount">Clear</button>
                </div>
              </section>

              <section class="editor-panel compact-grid compact-grid--two">
                <label class="mini-field">
                  <span>What</span>
                  <input v-model="itemForm.name" class="mini-input" type="text" placeholder="Coffee" />
                </label>

                <label class="mini-field">
                  <span>Date</span>
                  <input v-model="itemForm.expense_date" class="mini-input" type="date" />
                </label>
              </section>

              <section class="editor-panel compact-grid compact-grid--two">
                <label class="mini-field">
                  <span>Ledger group</span>
                  <select v-model="itemForm.expense_collection_id" class="mini-input">
                    <option value="">No collection</option>
                    <option v-for="collection in recentCollections" :key="collection.id" :value="collection.id">{{ collection.name }}</option>
                  </select>
                </label>

                <label class="mini-field">
                  <span>Note</span>
                  <input v-model="itemForm.notes" class="mini-input" type="text" placeholder="Optional" />
                </label>
              </section>

              <section class="editor-panel category-zone">
                <div class="category-zone__header">
                  <span class="eyebrow">Category</span>
                  <div class="category-zone__actions">
                    <button class="category-action" type="button" aria-label="Add category" @click="showCategoryCreator = !showCategoryCreator">+</button>
                    <button class="category-action" type="button" aria-label="Delete selected category" :disabled="!canDeleteCategory || isDeletingCategory" @click="deleteSelectedCategory">-</button>
                  </div>
                </div>

                <div class="category-grid">
                  <button
                    v-for="category in categoryTiles"
                    :key="category.id"
                    class="category-tile"
                    :class="{ 'is-active': Number(itemForm.expense_category_id) === category.id }"
                    type="button"
                    @click="itemForm.expense_category_id = category.id"
                  >
                    <span class="category-tile__icon">{{ category.icon || '+' }}</span>
                    <span class="category-tile__label">{{ category.name }}</span>
                  </button>
                </div>

                <div v-if="showCategoryCreator" class="category-creator">
                  <label class="mini-field">
                    <span>Name</span>
                    <input v-model="categoryForm.name" class="mini-input" type="text" placeholder="Custom" />
                  </label>
                  <label class="mini-field mini-field--icon">
                    <span>Icon</span>
                    <input v-model="categoryForm.icon" class="mini-input" type="text" placeholder="*" />
                  </label>
                  <button class="inline-save" type="button" :disabled="creatingCategory" @click="saveCategory">{{ creatingCategory ? '...' : 'Save' }}</button>
                </div>
              </section>
            </template>

            <section v-else class="editor-panel">
              <label class="mini-field">
                <span>Collection name</span>
                <input v-model="collectionForm.name" class="mini-input mini-input--hero" type="text" placeholder="Weekend trip" />
              </label>
            </section>

            <p v-if="errorMessage" class="editor-error">{{ errorMessage }}</p>
          </div>

          <div v-if="mode === 'item'" class="editor-dock">
            <div class="keypad">
              <button class="keypad__key" type="button" @click="appendAmount('1')">1</button>
              <button class="keypad__key" type="button" @click="appendAmount('2')">2</button>
              <button class="keypad__key" type="button" @click="appendAmount('3')">3</button>
              <button class="keypad__key keypad__key--utility" type="button" @click="clearAmount">Clear</button>

              <button class="keypad__key" type="button" @click="appendAmount('4')">4</button>
              <button class="keypad__key" type="button" @click="appendAmount('5')">5</button>
              <button class="keypad__key" type="button" @click="appendAmount('6')">6</button>
              <button class="keypad__key keypad__key--utility" type="button" @click="backspaceAmount">
                <IconGlyph name="back" :size="16" />
              </button>

              <button class="keypad__key" type="button" @click="appendAmount('7')">7</button>
              <button class="keypad__key" type="button" @click="appendAmount('8')">8</button>
              <button class="keypad__key" type="button" @click="appendAmount('9')">9</button>
              <button class="keypad__key keypad__key--accent" type="button" :disabled="isSaving || isEditing" @click="saveAndAddAnother">
                {{ isEditing ? 'Saved' : 'Save +' }}
              </button>

              <button class="keypad__key" type="button" @click="appendAmount('.')">.</button>
              <button class="keypad__key" type="button" @click="appendAmount('0')">0</button>
              <button class="keypad__key keypad__key--utility" type="button" @click="appendDoubleZero">00</button>
              <button class="keypad__submit" type="submit" :disabled="isSaving">
                {{ isSaving ? 'Saving' : 'Done' }}
              </button>
            </div>
          </div>

          <div v-else class="editor-dock editor-dock--collection">
            <button class="collection-submit" type="submit" :disabled="isSaving">{{ isSaving ? 'Saving' : 'Done' }}</button>
          </div>
        </form>
      </section>
    </main>
  </div>
</template>

<style scoped>
.editor-screen {
  min-height: 100dvh;
  height: 100dvh;
  display: flex;
  flex-direction: column;
  gap: 12px;
  padding:
    max(10px, env(safe-area-inset-top))
    14px
    max(12px, env(safe-area-inset-bottom));
  background:
    radial-gradient(circle at top, rgba(255, 198, 88, 0.16), transparent 28%),
    linear-gradient(180deg, #141518 0%, #0b0c0f 100%);
  color: #f7f4ef;
  overflow: hidden;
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
  flex: 1 1 auto;
  min-height: 0;
  display: grid;
  grid-template-rows: auto minmax(0, 1fr);
  gap: 10px;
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
  min-height: 0;
  overflow: hidden;
}

.editor-form,
.editor-state {
  flex: 1 1 auto;
  min-height: 0;
}

.editor-form {
  display: flex;
  flex-direction: column;
  min-height: 0;
}

.editor-scroll {
  flex: 1 1 auto;
  min-height: 0;
  overflow-y: auto;
  display: grid;
  gap: 10px;
  padding: 14px 14px 10px;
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

.mini-input {
  width: 100%;
  min-height: 50px;
  padding: 0 14px;
  border-radius: 18px;
  border: 1px solid rgba(255, 255, 255, 0.06);
  background: rgba(255, 255, 255, 0.04);
  color: inherit;
  font-size: 0.96rem;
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

.category-action:disabled {
  color: rgba(255, 255, 255, 0.26);
}

.category-grid {
  display: grid;
  grid-template-columns: repeat(5, minmax(0, 1fr));
  gap: 8px;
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
  grid-template-columns: minmax(0, 1fr) 78px auto;
  gap: 8px;
  align-items: end;
}

.mini-field--icon .mini-input {
  text-align: center;
}

.amount-panel__display {
  position: relative;
  padding: 16px 18px;
  border-radius: 24px;
  background:
    radial-gradient(circle at top right, rgba(255, 208, 87, 0.1), transparent 38%),
    rgba(255, 255, 255, 0.04);
  border: 1px solid rgba(255, 255, 255, 0.06);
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

.amount-panel__clear {
  position: absolute;
  top: 14px;
  right: 14px;
  border: 0;
  background: transparent;
  color: rgba(255, 255, 255, 0.58);
  font-size: 0.74rem;
  font-weight: 700;
}

.editor-dock {
  flex-shrink: 0;
  padding: 10px 14px 0;
  background:
    linear-gradient(180deg, rgba(12, 13, 16, 0) 0%, rgba(12, 13, 16, 0.7) 12%, rgba(12, 13, 16, 1) 100%);
}

.editor-dock--collection {
  padding-bottom: 2px;
}

.keypad {
  display: grid;
  grid-template-columns: repeat(4, minmax(0, 1fr));
  gap: 8px;
  padding-bottom: max(6px, env(safe-area-inset-bottom));
}

.keypad__key,
.keypad__submit,
.collection-submit {
  min-height: 64px;
  border: 0;
  border-radius: 22px;
  font-size: 1.05rem;
  font-weight: 700;
  color: inherit;
}

.keypad__key {
  background: rgba(255, 255, 255, 0.055);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.03);
}

.keypad__key--utility {
  font-size: 0.86rem;
  color: rgba(255, 255, 255, 0.78);
}

.keypad__key--accent {
  font-size: 0.86rem;
  color: #17120a;
  background: linear-gradient(180deg, #ffd45f 0%, #ffbf3a 100%);
}

.keypad__submit,
.collection-submit {
  color: #17120a;
  background: linear-gradient(180deg, #ff8a65 0%, #e06d52 100%);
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
    grid-template-columns: repeat(4, minmax(0, 1fr));
  }

  .keypad__key,
  .keypad__submit,
  .collection-submit {
    min-height: 58px;
  }
}
</style>
