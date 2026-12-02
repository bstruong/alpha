import react from '@vitejs/plugin-react'
import { defineConfig } from 'vitest/config'

// Product / verification suite (RTL behavior). Invoked by task verification_test.rb.
export default defineConfig({
  plugins: [react()],
  test: {
    environment: 'jsdom',
    globals: false,
    cache: false,
    setupFiles: ['./src/test/setup.js'],
    include: ['src/product/**/*.product.test.{js,jsx}'],
    exclude: ['node_modules/**', 'dist/**'],
  },
})
