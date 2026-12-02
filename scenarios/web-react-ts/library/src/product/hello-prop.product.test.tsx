import { render, screen } from '@testing-library/react'
import { describe, expect, it } from 'vitest'
import { HelloGreeting } from '../components/HelloGreeting.tsx'

describe('hello-prop product', () => {
  it('renders the name prop', () => {
    render(<HelloGreeting name="Ada" />)
    expect(screen.getByTestId('hello-greeting')).toHaveTextContent('Hello, Ada!')
  })
})
