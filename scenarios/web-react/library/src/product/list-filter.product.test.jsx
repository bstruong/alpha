import { render, screen } from '@testing-library/react'
import { describe, expect, it } from 'vitest'
import { CatalogList } from '../components/CatalogList.jsx'

const ITEMS = [
  { id: '1', name: 'Apple' },
  { id: '2', name: 'Banana' },
  { id: '3', name: 'Cherry' },
]

describe('list-filter product', () => {
  it('filters by case-insensitive substring and shows all when empty', () => {
    const { rerender } = render(<CatalogList items={ITEMS} query="ban" />)
    expect(screen.getByText('Banana')).toBeInTheDocument()
    expect(screen.queryByText('Apple')).not.toBeInTheDocument()

    rerender(<CatalogList items={ITEMS} query="" />)
    expect(screen.getByText('Apple')).toBeInTheDocument()
    expect(screen.getByText('Banana')).toBeInTheDocument()
    expect(screen.getByText('Cherry')).toBeInTheDocument()
  })
})
