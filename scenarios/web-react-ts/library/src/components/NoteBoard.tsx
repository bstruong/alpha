import { useState, type FormEvent } from 'react'
import { useNotes } from '../hooks/useNotes.ts'
import { NoteList } from './NoteList.tsx'

export function NoteBoard() {
  const { notes, tagQuery, setTagQuery, addNote } = useNotes()
  const [title, setTitle] = useState('')
  const [tag, setTag] = useState('')

  function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (addNote({ title, tag })) {
      setTitle('')
      setTag('')
    }
  }

  return (
    <div className="stack" data-testid="note-board">
      <label htmlFor="note-board-tag-filter">
        Filter by tag
        <input
          id="note-board-tag-filter"
          type="search"
          value={tagQuery}
          onChange={(event) => setTagQuery(event.target.value)}
          data-testid="note-board-tag-filter"
        />
      </label>

      <form className="stack" onSubmit={handleSubmit} data-testid="note-board-form">
        <label htmlFor="note-board-title">
          Title
          <input
            id="note-board-title"
            type="text"
            name="title"
            value={title}
            onChange={(event) => setTitle(event.target.value)}
            data-testid="note-board-title"
          />
        </label>
        <label htmlFor="note-board-tag">
          Tag
          <input
            id="note-board-tag"
            type="text"
            name="tag"
            value={tag}
            onChange={(event) => setTag(event.target.value)}
            data-testid="note-board-tag"
          />
        </label>
        <button type="submit" data-testid="note-board-submit">
          Add note
        </button>
      </form>

      <NoteList notes={notes} />
    </div>
  )
}
