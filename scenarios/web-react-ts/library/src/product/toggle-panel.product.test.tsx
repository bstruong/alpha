import { render, screen } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { describe, expect, it } from 'vitest'
import { HelpPanel } from '../components/HelpPanel.tsx'

describe('toggle-panel product', () => {
  it('toggles help body visibility', async () => {
    const user = userEvent.setup()
    render(<HelpPanel />)

    expect(screen.queryByTestId('help-body')).not.toBeInTheDocument()
    await user.click(screen.getByTestId('help-toggle'))
    expect(screen.getByTestId('help-body')).toBeInTheDocument()
    await user.click(screen.getByTestId('help-toggle'))
    expect(screen.queryByTestId('help-body')).not.toBeInTheDocument()
  })
})
