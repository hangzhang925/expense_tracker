<script setup>
import { computed } from 'vue'

const props = defineProps({
  name: {
    type: String,
    required: true,
  },
  size: {
    type: Number,
    default: 20,
  },
})

const glyphs = {
  dashboard: {
    viewBox: '0 0 24 24',
    paths: ['M4 4h7v7H4z', 'M13 4h7v4h-7z', 'M13 10h7v10h-7z', 'M4 13h7v7H4z'],
  },
  list: {
    viewBox: '0 0 24 24',
    paths: ['M8 6h12', 'M8 12h12', 'M8 18h12', 'M4 6h.01', 'M4 12h.01', 'M4 18h.01'],
  },
  editor: {
    viewBox: '0 0 24 24',
    paths: ['M4 20h4l11-11-4-4L4 16v4z', 'M14 5l4 4'],
  },
  summary: {
    viewBox: '0 0 24 24',
    paths: ['M12 3a9 9 0 1 0 9 9h-9z', 'M13 3.2V11h7.8'],
  },
  logout: {
    viewBox: '0 0 24 24',
    paths: ['M10 17l1 1 5-5-5-5-1 1 3 3H4v2h9z', 'M20 5v14'],
  },
  google: {
    viewBox: '0 0 24 24',
    paths: ['M21.8 12.3c0-.8-.1-1.4-.2-2H12v3.8h5.6c-.2 1.1-.9 2.8-2.6 3.9l-.1.8 3.7 2.9.3.1c2.1-1.9 3.4-4.8 3.4-8.5z', 'M12 22c2.8 0 5.2-.9 7-2.6l-3.7-2.9c-1 .7-2.3 1.1-3.3 1.1-2.5 0-4.7-1.6-5.4-3.9H2.8v2.5C4.6 19.6 7.9 22 12 22z', 'M6.6 13.7c-.2-.7-.3-1.5-.3-2.2s.1-1.5.3-2.2V6.8H2.8A10 10 0 0 0 2 11.5c0 1.7.4 3.3 1.2 4.7z', 'M12 5.9c1.5 0 2.8.5 3.8 1.4l2.9-2.9C17.1 2.8 14.7 2 12 2 7.9 2 4.6 4.4 2.8 8.1l3.8 2.9C7.3 7.5 9.5 5.9 12 5.9z'],
  },
  search: {
    viewBox: '0 0 24 24',
    paths: ['M10.5 18a7.5 7.5 0 1 1 5.3-2.2l4.2 4.2', 'M9 6.5a4.5 4.5 0 0 0 0 9'],
  },
  category: {
    viewBox: '0 0 24 24',
    paths: ['M3 5h7v7H3z', 'M14 5h7v4h-7z', 'M14 12h7v7h-7z', 'M3 14h7v5H3z'],
  },
  receipt: {
    viewBox: '0 0 24 24',
    paths: ['M6 3h12v18l-2-1.2-2 1.2-2-1.2-2 1.2-2-1.2-2 1.2z', 'M8 8h8', 'M8 12h8', 'M8 16h5'],
  },
  plus: {
    viewBox: '0 0 24 24',
    paths: ['M12 5v14', 'M5 12h14'],
  },
  spark: {
    viewBox: '0 0 24 24',
    paths: ['M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z'],
  },
  calendar: {
    viewBox: '0 0 24 24',
    paths: ['M7 3v3M17 3v3M4 8h16', 'M5 6h14a1 1 0 0 1 1 1v11a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1z'],
  },
  chevronLeft: {
    viewBox: '0 0 24 24',
    paths: ['M14 6l-6 6 6 6'],
  },
  chevronRight: {
    viewBox: '0 0 24 24',
    paths: ['M10 6l6 6-6 6'],
  },
}

const glyph = computed(() => glyphs[props.name] || glyphs.spark)
</script>

<template>
  <svg
    :viewBox="glyph.viewBox"
    :width="size"
    :height="size"
    fill="none"
    xmlns="http://www.w3.org/2000/svg"
    class="icon-glyph"
  >
    <path
      v-for="path in glyph.paths"
      :key="path"
      :d="path"
      stroke="currentColor"
      stroke-width="1.8"
      stroke-linecap="round"
      stroke-linejoin="round"
    />
  </svg>
</template>
