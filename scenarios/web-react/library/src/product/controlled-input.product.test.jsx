import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { useState } from 'react'
import { describe, expect, it } from 'vitest'
import { SearchBox } from '../components/SearchBox.jsx'

function Harness() {
  const [value, setValue] = useState('')
  return (
    <>
      <SearchBox value={value} onChange={setValue} />
      <p data-testid="mirror">{value}</p>
    </>
  )
}

describe('controlled-input product', () => {
  it('keeps the input controlled via value and onChange', async () => {
    const user = userEvent.setup()
    render(<Harness />)
    const input = screen.getByTestId('search-box')
    await user.type(input, 'ban')
    expect(input).toHaveValue('ban')
    expect(screen.getByTestId('mirror')).toHaveTextContent('ban')
  })
})
