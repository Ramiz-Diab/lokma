# Lokma MVP screens in Tailwind

The 12 MVP screens from PRD 1.2 as plain HTML with Tailwind CSS classes, made from the "Lokma MVP UI" design canvas.
They are static mockups (no JavaScript), Arabic RTL, phone size 390×844.

- `index.html` shows every screen side by side. Open it in a browser.
- `Main.html` … `Admin.html` are one file per screen. Links between screens work, as on the canvas.
- `tailwind.config.js` holds the app's colours and font by name (`ink`, `accent`, `ai-tint`, `muted`, `safe`, `warn`…), the same values as `app/lib/core/theme.dart`.
- `tailwind.css` is the built CSS. The pages need no internet except for the IBM Plex Sans Arabic font from Google Fonts.

After you change a class, rebuild the CSS:

```
npx tailwindcss@3 -i input.css -o tailwind.css --minify
```

Dish photos come from Wikimedia Commons, under the licences listed in `assets/CREDITS.md`. They are for the demo only.
