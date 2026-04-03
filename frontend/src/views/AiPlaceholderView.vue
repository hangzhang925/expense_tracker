<script setup>
import IconGlyph from '../components/IconGlyph.vue'
</script>

<template>
  <div class="app-page">
    <header class="mobile-topbar mobile-topbar--spaced">
      <div class="expense-home__heading">
        <p class="expense-home__eyebrow">AI</p>
        <h1 class="expense-home__title">Coming soon</h1>
      </div>
    </header>

    <section class="placeholder-screen">
      <div class="placeholder-card">
        <div class="placeholder-card__icon">
          <IconGlyph name="sparkCircle" :size="32" />
        </div>
        <h2>AI assistant placeholder</h2>
        <p>This tab is reserved for future AI-powered insights, categorization help, and spending suggestions.</p>
      </div>
    </section>
  </div>
</template>
