import { truncateDisplayText } from '../format'

describe('truncateDisplayText', () => {
  it('strips whitespace and caps visible characters to five', () => {
    expect(truncateDisplayText('   Costco   run  ', 5)).toBe('Costc...')
    expect(truncateDisplayText('便当午餐加饮料', 5)).toBe('便当午餐加...')
    expect(truncateDisplayText('晚饭', 5)).toBe('晚饭')
  })
})
