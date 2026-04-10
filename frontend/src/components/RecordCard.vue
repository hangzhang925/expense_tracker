<script setup>
import { useRouter } from 'vue-router'

import AvatarBadge from './AvatarBadge.vue'
import IconGlyph from './IconGlyph.vue'
import { formatShortDate } from '../utils/format'

const props = defineProps({
  record: {
    type: Object,
    required: true,
  },
})

const router = useRouter()

function openEditor() {
  router.push({
    name: 'editor',
    query: {
      kind: props.record.record_type,
      id: props.record.id,
    },
  })
}
</script>

<template>
  <article
    class="record-card"
    :class="`record-card--${record.record_type}`"
    role="button"
    tabindex="0"
    @click="openEditor"
    @keydown.enter.prevent="openEditor"
    @keydown.space.prevent="openEditor"
  >
    <div class="record-card__icon">
      <IconGlyph :name="record.record_type === 'collection' ? 'category' : 'receipt'" :size="18" />
    </div>

    <div class="record-card__content">
      <div class="record-card__heading">
        <strong>{{ record.title }}</strong>
        <span>{{ formatShortDate(record.date) }}</span>
      </div>
      <p>{{ record.subtitle }}</p>
      <div class="record-card__footer">
        <div v-if="record.category" class="record-card__category">
          <span>{{ record.category.name }}</span>
        </div>
        <div v-if="record.user" class="record-card__creator">
          <AvatarBadge :user="record.user" size="xs" />
          <span>{{ record.user.name }}</span>
        </div>
      </div>
    </div>

    <div class="record-card__meta">
      <strong>{{ record.amount }}</strong>
      <span>{{ record.record_type }}</span>
    </div>
  </article>
</template>
