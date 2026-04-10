function clamp(value, min, max) {
  return Math.min(Math.max(value, min), max)
}

function normalizeZero(value) {
  return Object.is(value, -0) ? 0 : value
}

export function computeCoverDimensions(imageWidth, imageHeight, stageSize) {
  if (!imageWidth || !imageHeight || !stageSize) {
    return { width: stageSize, height: stageSize }
  }

  const scale = Math.max(stageSize / imageWidth, stageSize / imageHeight)

  return {
    width: imageWidth * scale,
    height: imageHeight * scale,
  }
}

export function clampCropOffset({ x = 0, y = 0, zoom = 1, imageWidth, imageHeight, stageSize }) {
  const cover = computeCoverDimensions(imageWidth, imageHeight, stageSize)
  const renderedWidth = cover.width * zoom
  const renderedHeight = cover.height * zoom
  const maxOffsetX = Math.max(0, (renderedWidth - stageSize) / 2)
  const maxOffsetY = Math.max(0, (renderedHeight - stageSize) / 2)

  return {
    x: normalizeZero(clamp(x, -maxOffsetX, maxOffsetX)),
    y: normalizeZero(clamp(y, -maxOffsetY, maxOffsetY)),
  }
}

export function buildCroppedAvatarCanvas({ image, crop, outputSize = 512 }) {
  const stageSize = crop.stageSize || 1
  const canvas = document.createElement('canvas')
  canvas.width = outputSize
  canvas.height = outputSize

  const context = canvas.getContext('2d')
  if (!context) {
    throw new Error('Unable to prepare avatar preview')
  }

  const cover = computeCoverDimensions(image.naturalWidth, image.naturalHeight, stageSize)
  const drawScale = outputSize / stageSize
  const drawWidth = cover.width * crop.zoom * drawScale
  const drawHeight = cover.height * crop.zoom * drawScale
  const drawX = (outputSize - drawWidth) / 2 + crop.x * drawScale
  const drawY = (outputSize - drawHeight) / 2 + crop.y * drawScale

  context.clearRect(0, 0, outputSize, outputSize)
  context.drawImage(image, drawX, drawY, drawWidth, drawHeight)

  return canvas
}

export async function loadImageFromUrl(url) {
  const image = new Image()
  image.decoding = 'async'

  const loadPromise = new Promise((resolve, reject) => {
    image.onload = () => resolve(image)
    image.onerror = () => reject(new Error('Unable to load selected image'))
  })

  image.src = url
  return loadPromise
}

export async function createCroppedAvatarFile({ sourceUrl, fileName = 'avatar.png', crop, outputSize = 512, type = 'image/png' }) {
  const image = await loadImageFromUrl(sourceUrl)
  const canvas = buildCroppedAvatarCanvas({ image, crop, outputSize })

  const blob = await new Promise((resolve, reject) => {
    canvas.toBlob((result) => {
      if (result) {
        resolve(result)
        return
      }

      reject(new Error('Unable to create avatar image'))
    }, type)
  })

  const extension = type === 'image/jpeg' ? 'jpg' : 'png'
  const normalizedName = fileName.replace(/\.[^.]+$/, '')
  return new File([blob], `${normalizedName}.${extension}`, { type })
}
