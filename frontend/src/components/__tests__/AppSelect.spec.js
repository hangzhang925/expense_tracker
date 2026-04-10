import { mount } from '@vue/test-utils'

import AppSelect from '../AppSelect.vue'

describe('AppSelect', () => {
  it('emits the new value and closes after a selection', async () => {
    const wrapper = mount(AppSelect, {
      props: {
        modelValue: 6,
        options: [
          { label: 'Last 6 months', value: 6 },
          { label: 'Last 12 months', value: 12 },
        ],
      },
    })

    await wrapper.get('.app-select__trigger').trigger('click')
    expect(wrapper.find('.app-select__menu').exists()).toBe(true)

    await wrapper.get('.app-select__option:last-child').trigger('click')

    expect(wrapper.emitted('update:modelValue')).toEqual([[12]])
    expect(wrapper.find('.app-select__menu').exists()).toBe(false)
  })

  it('keeps the menu open when closeOnSelect is disabled', async () => {
    const wrapper = mount(AppSelect, {
      props: {
        modelValue: 'none',
        closeOnSelect: false,
        options: [
          { label: 'No comparison', value: 'none' },
          { label: 'Compare with last month', value: 'last_month' },
        ],
      },
    })

    await wrapper.get('.app-select__trigger').trigger('click')
    await wrapper.get('.app-select__option:last-child').trigger('click')

    expect(wrapper.emitted('update:modelValue')).toEqual([['last_month']])
    expect(wrapper.find('.app-select__menu').exists()).toBe(true)
  })
})
