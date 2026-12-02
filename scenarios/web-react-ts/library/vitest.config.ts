import react from '@vitejs/plugin-react'
import { defineConfig } from 'vitest/config'

export default defineConfig({
  plugins: [react()],
  test: {
    environment: 'jsdom',
    globals: false,
    cache: false,
    setupFiles: ['./src/test/setup.ts'],
    // Smoke suite only. Product asserts live in *.product.test.tsx and are
    // invoked by task verification_test.rb (mirrors frontend Cuprite split).
    include: ['src/**/*.test.{ts,tsx}'],
    exclude: [
      'node_modules/**',
      'dist/**',
      'src/**/*.product.test.{ts,tsx}',
    ],
  },
})
