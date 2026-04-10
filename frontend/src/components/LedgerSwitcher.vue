<script setup>
import AppSelect from './AppSelect.vue'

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
      <AppSelect
        :model-value="activeLedgerId || ''"
        :options="ledgers.map((ledger) => ({ label: ledger.name, value: ledger.id }))"
        placeholder="Choose ledger"
        @update:model-value="$emit('select-ledger', Number($event))"
      />
    </label>

    <button v-if="canSetDefault" class="button-secondary" type="button" @click="$emit('set-default')">Set default</button>
  </div>
</template>
