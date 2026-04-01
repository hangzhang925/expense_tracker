import { defineConfig } from "vite";
import vue from "@vitejs/plugin-vue";
import { VitePWA } from "vite-plugin-pwa";

export default defineConfig({
  plugins: [
    vue(),
    VitePWA({
      registerType: "autoUpdate",
      includeAssets: [ "icon.svg" ],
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
            src: "/icon.svg",
            sizes: "512x512",
            type: "image/svg+xml",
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
      "/summary": "http://127.0.0.1:3000",
      "/expenses": "http://127.0.0.1:3000",
      "/expense_items": "http://127.0.0.1:3000",
      "/expense_collections": "http://127.0.0.1:3000",
      "/expense_categories": "http://127.0.0.1:3000",
      "/rails": "http://127.0.0.1:3000"
    }
  }
});
