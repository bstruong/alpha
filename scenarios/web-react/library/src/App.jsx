import { useState } from 'react'
import { CatalogList } from './components/CatalogList.jsx'
import { HelloGreeting } from './components/HelloGreeting.jsx'
import { HelpPanel } from './components/HelpPanel.jsx'
import { NoteBoard } from './components/NoteBoard.jsx'
import { NoteForm } from './components/NoteForm.jsx'
import { SearchBox } from './components/SearchBox.jsx'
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
        <p>Vite + React component playground for graded trials.</p>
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
