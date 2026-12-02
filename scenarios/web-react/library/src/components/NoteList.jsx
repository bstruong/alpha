export function NoteList({ notes }) {
  return (
    <ul className="item-list" data-testid="note-board-list">
      {notes.map((note) => (
        <li key={note.id} data-title={note.title} data-tag={note.tag}>
          <span data-testid="note-board-item-title">{note.title}</span>
          {note.tag ? (
            <span className="tag" data-testid="note-board-item-tag">
              {note.tag}
            </span>
          ) : null}
        </li>
      ))}
    </ul>
  )
}
