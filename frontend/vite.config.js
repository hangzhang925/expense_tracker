import { defineConfig } from "vite";
import vue from "@vitejs/plugin-vue";
import { VitePWA } from "vite-plugin-pwa";

export default defineConfig({
  test: {
    environment: "jsdom",
    globals: true
  },
  plugins: [
    vue(),
    VitePWA({
      registerType: "autoUpdate",
      manifestFilename: "manifest-20260402b.webmanifest",
      includeAssets: [ "icon.svg", "pwa-icon.svg", "wallet-apple-touch-icon.png", "wallet-icon-192.png", "wallet-icon-512.png" ],
      devOptions: {
        enabled: true
      },
      manifest: {
        name: "Expense Tracker",
        short_name: "Expenses",
        description: "Mobile-first expense tracker for fast capture and monthly summaries.",
        theme_color: "#cf5f38",
        background_color: "#f4ecde",
        display: "standalone",
        start_url: "/",
        icons: [
          {
            src: "wallet-icon-192.png",
            sizes: "192x192",
            type: "image/png"
          },
          {
            src: "wallet-icon-512.png",
            sizes: "512x512",
            type: "image/png"
          },
          {
            src: "wallet-icon-512.png",
            sizes: "512x512",
            type: "image/png",
            purpose: "any maskable"
          }
        ]
      },
      workbox: {
        globPatterns: [ "**/*.{js,css,html,svg}" ]
      }
    })
  ],
  server: {
    host: "127.0.0.1",
    port: 5173,
    allowedHosts: [ ".trycloudflare.com", "lyonexpense.com", "www.lyonexpense.com" ],
    proxy: {
      "/auth": "http://127.0.0.1:3000",
      "/ledgers": "http://127.0.0.1:3000",
      "/expenses": "http://127.0.0.1:3000",
      "/expense_items": "http://127.0.0.1:3000",
      "/expense_collections": "http://127.0.0.1:3000",
      "/expense_categories": "http://127.0.0.1:3000",
      "/users": "http://127.0.0.1:3000",
      "/rails": "http://127.0.0.1:3000"
    }
  }
});
