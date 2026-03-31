<template>
  <div class="app-shell">
    <header class="topbar">
      <div>
        <p class="eyebrow">{{ eyebrow }}</p>
        <h1>{{ title }}</h1>
      </div>
      <button class="ghost-button" type="button" @click="$emit('logout')">Log out</button>
    </header>

    <main class="page-slot">
      <slot />
    </main>

    <nav class="bottom-nav" aria-label="Primary">
      <RouterLink to="/summary" class="nav-pill">Summary</RouterLink>
      <RouterLink to="/expenses" class="nav-pill">Feed</RouterLink>
      <RouterLink to="/editor" class="nav-pill nav-pill-accent">Add</RouterLink>
    </nav>
  </div>
</template>

<script setup>
defineProps({
  eyebrow: {
    type: String,
    default: "Expense Tracker"
  },
  title: {
    type: String,
    required: true
  }
});

defineEmits([ "logout" ]);
</script>
