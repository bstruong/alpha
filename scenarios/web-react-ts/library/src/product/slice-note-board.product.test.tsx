import { render, screen, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it } from 'vitest'
import { NoteBoard } from '../components/NoteBoard.tsx'

describe('slice-note-board product', () => {
  it('adds tagged notes and filters the board by exact tag (case-insensitive)', async () => {
    const user = userEvent.setup()
    render(<NoteBoard />)

    const list = screen.getByTestId('note-board-list')
    expect(within(list).getAllByTestId('note-board-item-title')).toHaveLength(3)

    await user.type(screen.getByTestId('note-board-tag-filter'), 'work')
    expect(within(list).getAllByTestId('note-board-item-title')).toHaveLength(2)
    expect(within(list).queryByText('Buy milk')).not.toBeInTheDocument()
    expect(within(list).getByText('Ship alpha')).toBeInTheDocument()
    expect(within(list).getAllByTestId('note-board-item-tag').every((el) => el.textContent === 'work')).toBe(true)

    await user.clear(screen.getByTestId('note-board-tag-filter'))
    expect(within(list).getAllByTestId('note-board-item-title')).toHaveLength(3)

    await user.type(screen.getByTestId('note-board-title'), 'Pack lunch')
    await user.type(screen.getByTestId('note-board-tag'), 'errands')
    await user.click(screen.getByTestId('note-board-submit'))

    expect(within(list).getByText('Pack lunch')).toBeInTheDocument()
    const added = within(list).getByText('Pack lunch').closest('li')
    expect(added).not.toBeNull()
    expect(within(added as HTMLElement).getByTestId('note-board-item-tag')).toHaveTextContent('errands')

    await user.clear(screen.getByTestId('note-board-tag-filter'))
    await user.type(screen.getByTestId('note-board-tag-filter'), 'ERRANDS')
    expect(within(list).getAllByTestId('note-board-item-title')).toHaveLength(2)
    expect(within(list).getByText('Buy milk')).toBeInTheDocument()
    expect(within(list).getByText('Pack lunch')).toBeInTheDocument()
    expect(within(list).queryByText('Ship alpha')).not.toBeInTheDocument()
  })
})
