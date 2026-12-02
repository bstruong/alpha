PM ticket: Note board needs tagged notes end-to-end across hook + components.

Ship a multi-file slice so a user can:
1. Add a note with a title and optional tag (`#note-board-tag`).
2. See that tag on the note in the board list.
3. Filter the board by exact tag via `#note-board-tag-filter` (case-insensitive; empty shows all).

Wire `src/hooks/useNotes.ts`, `src/components/NoteBoard.tsx`, and `src/components/NoteList.tsx`. Leave `bin/rails test` green.
