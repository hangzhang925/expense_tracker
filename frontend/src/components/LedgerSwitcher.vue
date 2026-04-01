<script setup>
defineProps({
  ledgers: {
    type: Array,
    default: () => [],
  },
  activeLedgerId: {
    type: Number,
    default: null,
  },
  canSetDefault: {
    type: Boolean,
    default: false,
  },
})

defineEmits(['select-ledger', 'set-default'])
</script>

<template>
  <div class="ledger-switcher">
    <label class="field ledger-switcher__field">
      <span class="field__label">Ledger</span>
      <select class="select" :value="activeLedgerId || ''" @change="$emit('select-ledger', Number($event.target.value))">
        <option v-for="ledger in ledgers" :key="ledger.id" :value="ledger.id">
          {{ ledger.name }}
        </option>
      </select>
    </label>

    <button v-if="canSetDefault" class="button-secondary" type="button" @click="$emit('set-default')">Set default</button>
  </div>
</template>
