import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it } from 'vitest'
import { NoteForm } from '../components/NoteForm.tsx'

describe('form-submit-state product', () => {
  it('disables submit until title is non-empty, then saves', async () => {
    const user = userEvent.setup()
    render(<NoteForm />)

    const submit = screen.getByTestId('note-submit')
    expect(submit).toBeDisabled()

    await user.type(screen.getByTestId('note-title'), '   ')
    expect(submit).toBeDisabled()

    await user.clear(screen.getByTestId('note-title'))
    await user.type(screen.getByTestId('note-title'), 'Ship it')
    expect(submit).toBeEnabled()

    await user.click(submit)
    expect(screen.getByTestId('note-saved')).toHaveTextContent('Saved: Ship it')
  })
})
