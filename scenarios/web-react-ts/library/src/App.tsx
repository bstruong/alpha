import { useState } from 'react'
import { CatalogList } from './components/CatalogList.tsx'
import { HelloGreeting } from './components/HelloGreeting.tsx'
import { HelpPanel } from './components/HelpPanel.tsx'
import { NoteBoard } from './components/NoteBoard.tsx'
import { NoteForm } from './components/NoteForm.tsx'
import { SearchBox } from './components/SearchBox.tsx'
import './App.css'

const CATALOG = [
  { id: '1', name: 'Apple' },
  { id: '2', name: 'Banana' },
  { id: '3', name: 'Cherry' },
]

export default function App() {
  const [query, setQuery] = useState('')

  return (
    <main className="app-shell">
      <header>
        <h1>Alpha Notes Lab</h1>
        <p>Vite + React (TypeScript) component playground for graded trials.</p>
      </header>

      <section className="panel" aria-labelledby="hello-heading">
        <h2 id="hello-heading">Greeting</h2>
        <HelloGreeting name="Ada" />
      </section>

      <section className="panel" aria-labelledby="search-heading">
        <h2 id="search-heading">Catalog</h2>
        <div className="stack">
          <SearchBox value={query} onChange={setQuery} />
          <p data-testid="search-value">Query: {query}</p>
          <CatalogList items={CATALOG} query={query} />
        </div>
      </section>

      <section className="panel" aria-labelledby="form-heading">
        <h2 id="form-heading">New note</h2>
        <NoteForm />
      </section>

      <section className="panel" aria-labelledby="board-heading">
        <h2 id="board-heading">Note board</h2>
        <NoteBoard />
      </section>

      <section className="panel" aria-labelledby="help-heading">
        <h2 id="help-heading">Help</h2>
        <HelpPanel />
      </section>
    </main>
  )
}
