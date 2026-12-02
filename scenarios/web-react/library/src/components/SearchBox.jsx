export function SearchBox({ value, onChange, id = 'search-query', label = 'Search' }) {
  return (
    <label htmlFor={id}>
      {label}
      <input
        id={id}
        type="search"
        name="query"
        value={value}
        onChange={(event) => onChange(event.target.value)}
        data-testid="search-box"
      />
    </label>
  )
}
