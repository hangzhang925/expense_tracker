import AiPlaceholderView from '../views/AiPlaceholderView.vue'
import ExpenseDetailView from '../views/ExpenseDetailView.vue'
import ExpenseHomeView from '../views/ExpenseHomeView.vue'
import EditorView from '../views/EditorView.vue'
import InviteMemberView from '../views/InviteMemberView.vue'
import LoginView from '../views/LoginView.vue'
import ProfileView from '../views/ProfileView.vue'
import SettingsView from '../views/SettingsView.vue'
import SummaryView from '../views/SummaryView.vue'

export const routes = [
  { path: '/', redirect: '/expense' },
  { path: '/login', name: 'login', component: LoginView },
  { path: '/expense', name: 'expense', component: ExpenseHomeView, meta: { requiresAuth: true, chrome: 'root' } },
  { path: '/summary', name: 'summary', component: SummaryView, meta: { requiresAuth: true, chrome: 'root' } },
  { path: '/expense/:recordType/:id', name: 'expense-detail', component: ExpenseDetailView, meta: { requiresAuth: true, chrome: 'detail' } },
  { path: '/ai', name: 'ai', component: AiPlaceholderView, meta: { requiresAuth: true, chrome: 'root' } },
  { path: '/editor', name: 'editor', component: EditorView, meta: { requiresAuth: true } },
  { path: '/settings', name: 'settings', component: SettingsView, meta: { requiresAuth: true } },
  { path: '/profile', name: 'profile', component: ProfileView, meta: { requiresAuth: true } },
  { path: '/settings/invite-member', name: 'invite-member', component: InviteMemberView, meta: { requiresAuth: true } },
  { path: '/dashboard', redirect: '/expense' },
  { path: '/combined', redirect: '/expense' },
]
