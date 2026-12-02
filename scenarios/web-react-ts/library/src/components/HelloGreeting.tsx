type HelloGreetingProps = {
  name: string
}

export function HelloGreeting({ name }: HelloGreetingProps) {
  return <p data-testid="hello-greeting">Hello, {name}!</p>
}
