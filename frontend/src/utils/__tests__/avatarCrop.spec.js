import { describe, expect, it } from 'vitest'

import { clampCropOffset, computeCoverDimensions } from '../avatarCrop'

describe('avatar crop utilities', () => {
  it('computes cover dimensions that fill the crop stage', () => {
    expect(computeCoverDimensions(1200, 800, 240)).toEqual({
      width: 360,
      height: 240,
    })
    expect(computeCoverDimensions(800, 1200, 240)).toEqual({
      width: 240,
      height: 360,
    })
  })

  it('clamps crop offsets so the image always covers the stage', () => {
    expect(
      clampCropOffset({
        x: 200,
        y: -200,
        zoom: 1,
        imageWidth: 1200,
        imageHeight: 800,
        stageSize: 240,
      }),
    ).toEqual({
      x: 60,
      y: 0,
    })
  })
})
