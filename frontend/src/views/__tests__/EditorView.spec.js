import { flushPromises, mount } from '@vue/test-utils'

import EditorView from '../EditorView.vue'

const mocks = vi.hoisted(() => ({
  api: {
    getMerchantSuggestions: vi.fn(),
  },
}))

const replace = vi.fn()
const push = vi.fn()

const route = {
  query: {},
}

const authStore = {
  activeLedgerId: 1,
  activeLedger: { name: 'Dev Sandbox' },
}

const aiStore = {
  bootstrap: vi.fn().mockResolvedValue(undefined),
  openThreadFromQuery: vi.fn().mockResolvedValue(undefined),
  linkExpense: vi.fn().mockResolvedValue(undefined),
  draft: null,
}

const catalogStore = {
  categories: [
    { id: 1, name: 'Childcare', icon: 'gift', scope_kind: 'global' },
    { id: 2, name: 'Dining', icon: 'utensils', scope_kind: 'custom' },
  ],
  collections: [],
  bootstrap: vi.fn().mockResolvedValue(undefined),
  getCollectionById: vi.fn().mockResolvedValue({ id: 9, name: 'Weekend trip', notes: 'Bring snacks' }),
  getItemById: vi.fn().mockResolvedValue(null),
  createCategory: vi.fn(),
  updateCategory: vi.fn(),
  deleteCategory: vi.fn(),
  createCollection: vi.fn(),
  updateCollection: vi.fn(),
  createItem: vi.fn(),
  updateItem: vi.fn(),
}

const recordsStore = {
  bootstrap: vi.fn().mockResolvedValue(undefined),
}

vi.mock('vue-router', () => ({
  useRoute: () => route,
  useRouter: () => ({
    replace,
    push,
  }),
}))

vi.mock('../../stores/auth', () => ({
  useAuthStore: () => authStore,
}))

vi.mock('../../stores/ai', () => ({
  useAiStore: () => aiStore,
}))

vi.mock('../../stores/catalog', () => ({
  useCatalogStore: () => catalogStore,
}))

vi.mock('../../stores/records', () => ({
  useRecordsStore: () => recordsStore,
}))

vi.mock('../../services/api', () => ({
  api: mocks.api,
}))

describe('EditorView', () => {
  beforeEach(() => {
    route.query = {}
    replace.mockReset()
    push.mockReset()
    catalogStore.bootstrap.mockClear()
    catalogStore.getCollectionById.mockClear()
    catalogStore.getItemById.mockClear()
    catalogStore.createCategory.mockReset()
    catalogStore.updateCategory.mockReset()
    catalogStore.createItem.mockReset()
    mocks.api.getMerchantSuggestions.mockReset()
    mocks.api.getMerchantSuggestions.mockResolvedValue([])
  })

  it('renders a single create expense button in item mode', async () => {
    const wrapper = mount(EditorView)
    await flushPromises()

    expect(wrapper.text()).toContain('Category')
    expect(wrapper.text()).toContain('Merchant')
    expect(wrapper.find('.editor-action--primary').exists()).toBe(true)
    expect(wrapper.text()).toContain('Create expense')
    expect(wrapper.find('.collection-submit').exists()).toBe(false)
  })

  it('renders the full-width collection submit button in collection mode', async () => {
    route.query = { kind: 'collection' }

    const wrapper = mount(EditorView)
    await flushPromises()

    const button = wrapper.get('.collection-submit')
    expect(button.classes()).toContain('collection-submit--full')
    expect(button.text()).toBe('Done')
    expect(wrapper.find('.editor-action--primary').exists()).toBe(false)
  })

  it('shows and submits collection notes in collection mode', async () => {
    route.query = { kind: 'collection', id: '9' }
    catalogStore.updateCollection.mockResolvedValue({ id: 9, name: 'Weekend trip', notes: 'Bring snacks' })

    const wrapper = mount(EditorView)
    await flushPromises()

    const textarea = wrapper.get('textarea')
    expect(textarea.element.value).toBe('Bring snacks')

    await textarea.setValue('Flight + hotel notes')
    await wrapper.get('form').trigger('submit.prevent')
    await flushPromises()

    expect(catalogStore.updateCollection).toHaveBeenCalledWith(9, {
      name: 'Weekend trip',
      notes: 'Flight + hotel notes',
    })
  })

  it('loads merchant suggestions for the selected category and submits without a name field', async () => {
    catalogStore.createItem.mockResolvedValue({ id: 22 })
    mocks.api.getMerchantSuggestions.mockResolvedValue([{ merchant: 'Costco', usage_count: 3 }])

    const wrapper = mount(EditorView)
    await flushPromises()

    await wrapper.findAll('.category-tile')[1].trigger('click')
    await wrapper.find('input[placeholder="Costco"]').setValue('Co')
    await new Promise((resolve) => setTimeout(resolve, 160))
    await flushPromises()

    expect(mocks.api.getMerchantSuggestions).toHaveBeenLastCalledWith(1, {
      expense_category_id: 2,
      query: 'Co',
    })
    expect(wrapper.text()).toContain('Costco')

    await wrapper.get('.merchant-suggestion').trigger('click')
    await wrapper.find('input[placeholder="0.00"]').setValue('12.30')
    await wrapper.find('input[type="date"]').setValue('2026-04-05')
    await wrapper.find('input[placeholder="Optional"]').setValue('snacks')
    await wrapper.get('form').trigger('submit.prevent')
    await flushPromises()

    expect(catalogStore.createItem).toHaveBeenCalledWith({
      merchant: 'Costco',
      amount: 12.3,
      expense_date: '2026-04-05',
      notes: 'snacks',
      expense_category_id: 2,
      expense_collection_id: null,
      metadata: {},
    })
  })

  it('clears merchant when the user changes category tiles', async () => {
    const wrapper = mount(EditorView)
    await flushPromises()

    const merchantInput = wrapper.find('input[placeholder="Costco"]')
    await merchantInput.setValue('Parking garage')
    await wrapper.findAll('.category-tile')[1].trigger('click')

    expect(merchantInput.element.value).toBe('')
  })

  it('loads the existing merchant when editing an expense', async () => {
    route.query = { id: '42' }
    catalogStore.getItemById.mockResolvedValueOnce({
      id: 42,
      merchant: 'Din Tai Fung',
      amount: '18.50',
      expense_date: '2026-04-05',
      expense_category_id: 2,
      expense_collection_id: null,
      notes: 'Lunch',
    })

    const wrapper = mount(EditorView)
    await flushPromises()

    expect(wrapper.get('input[placeholder="Costco"]').element.value).toBe('Din Tai Fung')
    expect(wrapper.get('input[placeholder="0.00"]').element.value).toBe('18.50')
  })

  it('submits an expense without a merchant', async () => {
    catalogStore.createItem.mockResolvedValue({ id: 24 })

    const wrapper = mount(EditorView)
    await flushPromises()

    await wrapper.find('input[placeholder="0.00"]').setValue('12.30')
    await wrapper.find('input[type="date"]').setValue('2026-04-05')
    await wrapper.find('input[placeholder="Optional"]').setValue('snacks')
    await wrapper.get('form').trigger('submit.prevent')
    await flushPromises()

    expect(catalogStore.createItem).toHaveBeenCalledWith({
      merchant: '',
      amount: 12.3,
      expense_date: '2026-04-05',
      notes: 'snacks',
      expense_category_id: 1,
      expense_collection_id: null,
      metadata: {},
    })
    expect(wrapper.text()).not.toContain('Merchant is required')
  })

  it('opens edit mode for a selected custom category and only updates its icon', async () => {
    catalogStore.updateCategory.mockResolvedValue({ id: 2, name: 'Dining', icon: '🚗', scope_kind: 'custom' })

    const wrapper = mount(EditorView)
    await flushPromises()

    await wrapper.findAll('.category-tile')[1].trigger('click')
    await wrapper.find('button[aria-label="Edit selected category icon"]').trigger('click')

    const nameInput = wrapper.find('input[placeholder="Custom"]')
    expect(nameInput.element.value).toBe('Dining')
    expect(nameInput.attributes('disabled')).toBeDefined()

    await wrapper.find('.mini-input--icon').setValue('🚗')
    await wrapper.find('.inline-save').trigger('click')
    await flushPromises()

    expect(catalogStore.updateCategory).toHaveBeenCalledWith(2, { icon: '🚗' })
  })

  it('shows duplicate category errors from create', async () => {
    catalogStore.createCategory.mockRejectedValue(new Error('Name has already been taken'))

    const wrapper = mount(EditorView)
    await flushPromises()

    await wrapper.find('button[aria-label="Add category"]').trigger('click')
    await wrapper.find('input[placeholder="Custom"]').setValue('Dining')
    await wrapper.find('.mini-input--icon').setValue('🧾')
    await wrapper.find('.inline-save').trigger('click')
    await flushPromises()

    expect(wrapper.text()).toContain('Name has already been taken')
  })

  it('shows an error when category icon is not a single symbol', async () => {
    const wrapper = mount(EditorView)
    await flushPromises()

    await wrapper.find('button[aria-label="Add category"]').trigger('click')
    await wrapper.find('input[placeholder="Custom"]').setValue('Parking')
    await wrapper.find('.mini-input--icon').setValue('ab')
    await wrapper.find('.inline-save').trigger('click')
    await flushPromises()

    expect(wrapper.text()).toContain('Icon must be a single symbol or built-in icon name')
    expect(catalogStore.createCategory).not.toHaveBeenCalled()
  })
})
