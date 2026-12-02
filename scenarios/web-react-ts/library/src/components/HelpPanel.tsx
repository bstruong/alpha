import { useState } from 'react'

export function HelpPanel() {
  const [open, setOpen] = useState(false)

  return (
    <div className="stack" data-testid="help-panel">
      <div className="row">
        <button
          type="button"
          className="secondary"
          onClick={() => setOpen((value) => !value)}
          aria-expanded={open}
          data-testid="help-toggle"
        >
          {open ? 'Hide help' : 'Show help'}
        </button>
      </div>
      {open ? (
        <p data-testid="help-body">
          Use search to filter catalog names. Note titles must be non-empty before save.
        </p>
      ) : null}
    </div>
  )
}
