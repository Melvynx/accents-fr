import { defineConfig } from "cf/config";

export default defineConfig({
  worker: {
    "name": "accentfr",
    "compatibilityDate": "2026-10-06",
    "observability": {
      "enabled": true
    },
    "domains": ["accentfr.melvynx.dev"]
  }
});
