import { flushPromises, mount } from '@vue/test-utils'

import AiPlaceholderView from '../AiPlaceholderView.vue'

const replace = vi.fn()
const push = vi.fn()

const route = {
  query: {},
}

const authStore = {
  activeLedgerId: 1,
}

const aiStore = {
  threads: [],
  activeThreadId: null,
  activeThread: null,
  draft: null,
  sessionNotice: null,
  messages: [],
  visibleMessages: [],
  sending: false,
  bootstrap: vi.fn().mockResolvedValue(undefined),
  openThreadFromQuery: vi.fn().mockResolvedValue(undefined),
  selectThread: vi.fn().mockResolvedValue(undefined),
  sendMessage: vi.fn().mockResolvedValue(undefined),
  confirmDraft: vi.fn().mockResolvedValue(undefined),
  discardDraft: vi.fn().mockResolvedValue(undefined),
  clearWorkspace: vi.fn(),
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

describe('AiPlaceholderView', () => {
  beforeEach(() => {
    route.query = {}
    replace.mockReset()
    push.mockReset()
    aiStore.threads = [
      {
        id: 9,
        title: 'Costco',
        status: 'closed',
        last_message_at: '2026-04-05T00:00:00Z',
        last_message_preview: 'Done. I saved Costco for $25.00.',
        draft: {
          merchant_name: 'Costco',
          amount: '25.00',
          expense_date: '2026-04-05',
          status: 'confirmed',
          category: { name: 'Grocery' },
          confirmed_expense_item_id: 12,
        },
      },
    ]
    aiStore.activeThreadId = null
    aiStore.activeThread = null
    aiStore.draft = null
    aiStore.sessionNotice = null
    aiStore.messages = []
    aiStore.visibleMessages = []
  })

  it('renders a clean entrypoint and history list by default', async () => {
    const wrapper = mount(AiPlaceholderView)
    await flushPromises()

    expect(wrapper.text()).toContain('Chat with AI')
    expect(wrapper.text()).toContain('Past conversations')
    expect(wrapper.text()).toContain('Costco')
    expect(wrapper.text()).toContain('Completed')
  })

  it('renders expense details when a conversation is open', async () => {
    aiStore.activeThreadId = 9
    aiStore.activeThread = aiStore.threads[0]
    aiStore.draft = {
      merchant_name: 'Costco',
      amount: '25.00',
      expense_date: '2026-04-05',
      status: 'confirmed',
      category: { name: 'Grocery' },
      has_receipt: false,
      confirmed_expense_item_id: 12,
    }
    aiStore.messages = [{ id: 1, role: 'assistant', content: 'Saved it.' }]
    aiStore.visibleMessages = aiStore.messages

    const wrapper = mount(AiPlaceholderView)
    await flushPromises()

    expect(wrapper.text()).toContain('Merchant')
    expect(wrapper.text()).toContain('Grocery')
    expect(wrapper.text()).toContain('Open item')
    expect(wrapper.text()).toContain('Saved it.')
  })
})
