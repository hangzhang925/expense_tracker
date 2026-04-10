<script setup>
import { computed, ref, watch } from 'vue'

import { clampCropOffset, computeCoverDimensions } from '../utils/avatarCrop'

const props = defineProps({
  imageUrl: {
    type: String,
    required: true,
  },
  imageWidth: {
    type: Number,
    required: true,
  },
  imageHeight: {
    type: Number,
    required: true,
  },
  fileName: {
    type: String,
    default: 'avatar.png',
  },
})

const emit = defineEmits(['cancel', 'confirm'])

const stageSize = 264
const zoom = ref(1)
const offset = ref({ x: 0, y: 0 })
const dragState = ref(null)

const cover = computed(() => computeCoverDimensions(props.imageWidth, props.imageHeight, stageSize))
const imageStyle = computed(() => ({
  width: `${cover.value.width}px`,
  height: `${cover.value.height}px`,
  transform: `translate(calc(-50% + ${offset.value.x}px), calc(-50% + ${offset.value.y}px)) scale(${zoom.value})`,
}))

function clampOffset(nextOffset = offset.value, nextZoom = zoom.value) {
  return clampCropOffset({
    ...nextOffset,
    zoom: nextZoom,
    imageWidth: props.imageWidth,
    imageHeight: props.imageHeight,
    stageSize,
  })
}

function onPointerDown(event) {
  dragState.value = {
    pointerId: event.pointerId,
    startX: event.clientX,
    startY: event.clientY,
    originX: offset.value.x,
    originY: offset.value.y,
  }

  event.currentTarget.setPointerCapture?.(event.pointerId)
}

function onPointerMove(event) {
  if (!dragState.value || dragState.value.pointerId !== event.pointerId) {
    return
  }

  offset.value = clampOffset({
    x: dragState.value.originX + (event.clientX - dragState.value.startX),
    y: dragState.value.originY + (event.clientY - dragState.value.startY),
  })
}

function clearDrag(event) {
  if (dragState.value?.pointerId === event.pointerId) {
    dragState.value = null
  }
}

function confirmCrop() {
  emit('confirm', {
    x: offset.value.x,
    y: offset.value.y,
    zoom: zoom.value,
    stageSize,
  })
}

watch(zoom, (nextZoom) => {
  offset.value = clampOffset(offset.value, nextZoom)
})
</script>

<template>
  <div class="sheet-dialog-layer avatar-crop-layer">
    <div class="sheet-dialog-layer__scrim" @click="$emit('cancel')"></div>

    <section class="sheet-dialog avatar-crop-dialog">
      <div class="sheet-dialog__header">
        <div>
          <p class="sheet-label">Adjust avatar</p>
          <h3>{{ fileName }}</h3>
        </div>
      </div>

      <div
        class="avatar-crop-stage"
        @pointerdown="onPointerDown"
        @pointermove="onPointerMove"
        @pointerup="clearDrag"
        @pointercancel="clearDrag"
        @pointerleave="clearDrag"
      >
        <img :src="imageUrl" alt="Avatar crop preview" :style="imageStyle" draggable="false" />
        <div class="avatar-crop-stage__ring"></div>
      </div>

      <label class="field">
        <span class="field__label">Zoom</span>
        <input v-model.number="zoom" class="avatar-crop-dialog__slider" type="range" min="1" max="3" step="0.01" />
      </label>

      <div class="avatar-crop-dialog__actions">
        <button class="text-button text-button--muted" type="button" @click="$emit('cancel')">Cancel</button>
        <button class="primary-button primary-button--compact" type="button" @click="confirmCrop">Use photo</button>
      </div>
    </section>
  </div>
</template>

<style scoped>
.avatar-crop-layer {
  z-index: 60;
}

.avatar-crop-dialog {
  gap: 16px;
}

.avatar-crop-stage {
  position: relative;
  width: min(100%, 264px);
  aspect-ratio: 1;
  margin: 0 auto;
  overflow: hidden;
  border-radius: 28px;
  background:
    linear-gradient(180deg, rgba(255, 255, 255, 0.06), rgba(255, 255, 255, 0.03)),
    rgba(9, 10, 12, 0.96);
  touch-action: none;
}

.avatar-crop-stage img {
  position: absolute;
  top: 50%;
  left: 50%;
  transform-origin: center;
  user-select: none;
  -webkit-user-drag: none;
}

.avatar-crop-stage__ring {
  position: absolute;
  inset: 18px;
  border-radius: 50%;
  box-shadow:
    0 0 0 999px rgba(5, 5, 7, 0.56),
    inset 0 0 0 2px rgba(255, 255, 255, 0.92);
  pointer-events: none;
}

.avatar-crop-dialog__slider {
  width: 100%;
}

.avatar-crop-dialog__actions {
  display: flex;
  justify-content: flex-end;
  gap: 10px;
}
</style>
