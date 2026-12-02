import react from '@vitejs/plugin-react'
import { defineConfig } from 'vitest/config'

// Product / verification suite (RTL behavior). Invoked by task verification_test.rb.
export default defineConfig({
  plugins: [react()],
  test: {
    environment: 'jsdom',
    globals: false,
    cache: false,
    setupFiles: ['./src/test/setup.ts'],
    include: ['src/product/**/*.product.test.{ts,tsx}'],
    exclude: ['node_modules/**', 'dist/**'],
  },
})
