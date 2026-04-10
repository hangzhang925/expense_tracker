<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'

import { appSelectConfig } from '../config/appSelect'
import IconGlyph from './IconGlyph.vue'

const props = defineProps({
  modelValue: {
    type: [String, Number, null],
    default: '',
  },
  options: {
    type: Array,
    default: () => [],
  },
  placeholder: {
    type: String,
    default: 'Select',
  },
  disabled: {
    type: Boolean,
    default: false,
  },
  variant: {
    type: String,
    default: 'default',
  },
  closeOnSelect: {
    type: Boolean,
    default: appSelectConfig.closeOnSelect,
  },
})

const emit = defineEmits(['update:modelValue', 'change'])

const isOpen = ref(false)
const rootRef = ref(null)

const normalizedValue = computed(() => String(props.modelValue ?? ''))
const selectedOption = computed(() => props.options.find((option) => String(option.value ?? '') === normalizedValue.value) || null)

function close() {
  isOpen.value = false
}

function toggle() {
  if (props.disabled) return
  isOpen.value = !isOpen.value
}

function selectOption(option) {
  emit('update:modelValue', option.value)
  emit('change', option.value)
  if (props.closeOnSelect) {
    close()
  }
}

function handleDocumentPointer(event) {
  if (!rootRef.value?.contains(event.target)) {
    close()
  }
}

function handleEscape(event) {
  if (event.key === 'Escape') {
    close()
  }
}

onMounted(() => {
  document.addEventListener('pointerdown', handleDocumentPointer)
  document.addEventListener('keydown', handleEscape)
})

onBeforeUnmount(() => {
  document.removeEventListener('pointerdown', handleDocumentPointer)
  document.removeEventListener('keydown', handleEscape)
})
</script>

<template>
  <div ref="rootRef" class="app-select" :class="[`app-select--${variant}`, { 'is-open': isOpen, 'is-disabled': disabled }]">
    <button
      class="app-select__trigger"
      :class="{ 'is-placeholder': !selectedOption }"
      type="button"
      :disabled="disabled"
      :aria-expanded="isOpen ? 'true' : 'false'"
      @click.stop="toggle"
    >
      <span class="app-select__label">{{ selectedOption?.label || placeholder }}</span>
      <IconGlyph name="chevronDown" :size="16" class="app-select__icon" />
    </button>

    <div v-if="isOpen" class="app-select__menu" role="listbox">
      <button
        v-for="option in options"
        :key="`${option.value}`"
        class="app-select__option"
        :class="{ 'is-selected': String(option.value ?? '') === normalizedValue }"
        type="button"
        @click.stop="selectOption(option)"
      >
        <span>{{ option.label }}</span>
        <small v-if="option.description">{{ option.description }}</small>
      </button>
    </div>
  </div>
</template>

<style scoped>
.app-select {
  position: relative;
  display: grid;
  gap: 8px;
  z-index: 5;
}

.app-select.is-open {
  z-index: v-bind('appSelectConfig.openZIndex');
}

.app-select__trigger {
  box-sizing: border-box;
  width: 100%;
  min-height: 52px;
  padding: 0 16px;
  border: 1px solid rgba(255, 255, 255, 0.08);
  border-radius: 18px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  color: var(--ink, #f3f4f7);
  text-align: left;
  background: rgba(255, 255, 255, 0.04);
  box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.03);
}

.app-select__trigger.is-placeholder {
  color: rgba(255, 255, 255, 0.54);
}

.app-select__label {
  min-width: 0;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.app-select__icon {
  flex-shrink: 0;
  color: rgba(255, 255, 255, 0.62);
  transition: transform 160ms ease;
}

.app-select.is-open .app-select__trigger {
  border-color: rgba(255, 208, 87, 0.3);
  box-shadow: 0 0 0 4px rgba(255, 208, 87, 0.08);
}

.app-select.is-open .app-select__icon {
  transform: rotate(180deg);
}

.app-select__menu {
  position: absolute;
  top: calc(100% + 8px);
  left: 0;
  right: 0;
  display: grid;
  gap: 8px;
  padding: 10px;
  border-radius: 20px;
  background: linear-gradient(180deg, rgba(24, 25, 29, 0.995) 0%, rgba(18, 19, 23, 0.995) 100%);
  border: 1px solid rgba(255, 255, 255, 0.08);
  box-shadow: 0 18px 40px rgba(0, 0, 0, 0.3);
  backdrop-filter: blur(18px);
  max-height: min(280px, calc(100vh - 160px));
  overflow-y: auto;
  z-index: 30;
  isolation: isolate;
}

.app-select__option {
  width: 100%;
  min-height: 48px;
  padding: 12px 14px;
  border: 0;
  border-radius: 16px;
  display: grid;
  gap: 4px;
  justify-items: start;
  color: inherit;
  text-align: left;
  background: rgba(255, 255, 255, 0.05);
}

.app-select__option small {
  color: rgba(255, 255, 255, 0.54);
  font-size: 0.76rem;
}

.app-select__option.is-selected {
  color: #17120a;
  background: linear-gradient(180deg, #ffd45f 0%, #ffbf3a 100%);
}

.app-select__option.is-selected small {
  color: rgba(23, 18, 10, 0.72);
}

.app-select.is-disabled {
  opacity: 0.6;
}

.app-select--compact .app-select__trigger {
  min-height: 52px;
  border-radius: 18px;
  font-size: 0.96rem;
}

.app-select--compact .app-select__menu {
  padding: 8px;
  border-radius: 18px;
}
</style>
