import { useState, type FormEvent } from 'react'

type NoteFormProps = {
  onSubmit?: (title: string) => void
}

export function NoteForm({ onSubmit }: NoteFormProps) {
  const [title, setTitle] = useState('')
  const [submitted, setSubmitted] = useState<string | null>(null)
  const trimmed = title.trim()
  const valid = trimmed.length > 0

  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (!valid) return
    setSubmitted(trimmed)
    onSubmit?.(trimmed)
  }

  return (
    <form className="stack" onSubmit={handleSubmit} data-testid="note-form">
      <label htmlFor="note-title">
        Title
        <input
          id="note-title"
          type="text"
          name="title"
          value={title}
          onChange={(event) => setTitle(event.target.value)}
          aria-invalid={!valid && title.length > 0 ? 'true' : 'false'}
          data-testid="note-title"
        />
      </label>
      {!valid && title.length > 0 ? (
        <p className="error" role="alert">
          Title is required
        </p>
      ) : null}
      <button type="submit" disabled={!valid} data-testid="note-submit">
        Save note
      </button>
      {submitted ? (
        <p data-testid="note-saved">Saved: {submitted}</p>
      ) : null}
    </form>
  )
}
