import CombinedListView from '../views/CombinedListView.vue'
import EditorView from '../views/EditorView.vue'
import LoginView from '../views/LoginView.vue'
import SummaryView from '../views/SummaryView.vue'

export const routes = [
  { path: '/', redirect: '/dashboard' },
  { path: '/login', name: 'login', component: LoginView },
  { path: '/dashboard', name: 'summary', component: SummaryView, meta: { requiresAuth: true } },
  { path: '/combined', name: 'combined', component: CombinedListView, meta: { requiresAuth: true } },
  { path: '/editor', name: 'editor', component: EditorView, meta: { requiresAuth: true } },
]
