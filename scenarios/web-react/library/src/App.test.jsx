import { render, screen } from '@testing-library/react'
import { describe, expect, it } from 'vitest'
import App from './App.jsx'

describe('App smoke', () => {
  it('renders the lab shell', () => {
    render(<App />)
    expect(screen.getByRole('heading', { name: 'Alpha Notes Lab' })).toBeInTheDocument()
    expect(screen.getByTestId('catalog-list')).toBeInTheDocument()
    expect(screen.getByTestId('note-form')).toBeInTheDocument()
    expect(screen.getByTestId('note-board')).toBeInTheDocument()
  })
})
