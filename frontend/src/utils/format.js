export function formatCurrency(value, currency = 'USD') {
  const amount = Number(value || 0)
  return new Intl.NumberFormat('en-US', {
    style: 'currency',
    currency,
    maximumFractionDigits: 2,
  }).format(amount)
}

export function formatMonthLabel(monthKey) {
  if (!monthKey) {
    return ''
  }

  const date = new Date(`${monthKey}-01T00:00:00`)
  return new Intl.DateTimeFormat('en-US', { month: 'long', year: 'numeric' }).format(date)
}

export function formatShortDate(value) {
  if (!value) {
    return ''
  }

  return new Intl.DateTimeFormat('en-US', {
    month: 'short',
    day: 'numeric',
  }).format(new Date(`${value}T00:00:00`))
}

export function monthKeyFromDate(date = new Date()) {
  return date.toISOString().slice(0, 7)
}

export function shiftMonth(monthKey, delta) {
  const date = new Date(`${monthKey}-01T00:00:00`)
  date.setMonth(date.getMonth() + delta)
  return date.toISOString().slice(0, 7)
}

export function sortByRecentDate(records) {
  return [...records].sort((a, b) => String(b.date || '').localeCompare(String(a.date || '')))
}
