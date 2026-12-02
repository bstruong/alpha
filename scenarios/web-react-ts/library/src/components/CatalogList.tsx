export type CatalogItem = {
  id: string
  name: string
}

type CatalogListProps = {
  items: CatalogItem[]
  query: string
}

export function CatalogList({ items, query }: CatalogListProps) {
  const needle = query.trim().toLowerCase()
  const visible = items.filter((item) => {
    if (needle.length === 0) return true
    return item.name.toLowerCase().includes(needle)
  })

  return (
    <ul id="item-list" className="item-list" data-testid="catalog-list">
      {visible.map((item) => (
        <li key={item.id} data-name={item.name}>
          {item.name}
        </li>
      ))}
    </ul>
  )
}
