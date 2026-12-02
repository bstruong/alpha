import { useMemo, useState } from 'react'

export type Note = {
  id: string
  title: string
  tag: string
}

const SEED_NOTES: Note[] = [
  { id: '1', title: 'Ship alpha', tag: 'work' },
  { id: '2', title: 'Buy milk', tag: 'errands' },
  { id: '3', title: 'Write docs', tag: 'work' },
]

type AddNoteInput = {
  title: string
  tag?: string
}

export function useNotes(initialNotes: Note[] = SEED_NOTES) {
  const [notes, setNotes] = useState<Note[]>(initialNotes)
  const [tagQuery, setTagQuery] = useState('')

  function addNote({ title, tag }: AddNoteInput) {
    const trimmedTitle = title.trim()
    if (!trimmedTitle) return false
    const trimmedTag = (tag ?? '').trim()
    setNotes((prev) => [
      ...prev,
      {
        id: `n-${prev.length + 1}`,
        title: trimmedTitle,
        tag: trimmedTag,
      },
    ])
    return true
  }

  const visibleNotes = useMemo(() => {
    const needle = tagQuery.trim().toLowerCase()
    if (!needle) return notes
    return notes.filter((note) => note.tag.toLowerCase() === needle)
  }, [notes, tagQuery])

  return {
    notes: visibleNotes,
    tagQuery,
    setTagQuery,
    addNote,
  }
}
