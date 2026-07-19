# CVHere logo system

## Recommended files

- `cvhere-header.svg` — website navigation and application header.
- `cvhere-logo.svg` — full light-background lockup with tagline.
- `cvhere-logo-dark.svg` — full lockup for dark backgrounds.
- `cvhere-mark.svg` — primary app icon and social avatar.
- `cvhere-mark-flat.svg` — small-size and print-safe icon.
- `cvhere-logo-monochrome.svg` — one-color documents and printing.
- `favicon-32.png` — browser favicon fallback.
- `cvhere-icon-48.png` — small application icon.
- `cvhere-icon-192.png` and `cvhere-icon-512.png` — web manifest icons.

## Brand tokens

- Primary blue: `#2F66F3`
- Deep blue: `#1746B8`
- Ink: `#0B1533`
- Slate: `#596780`
- Pale background: `#F8FAFF`
- Pale border: `#DCE6FF`

## Usage

- Preserve the SVG aspect ratio and clear space of at least one blue endpoint
  square around the logo.
- Use the flat mark below 64 pixels.
- Do not recolor separate strokes arbitrarily, stretch the logo, rotate the
  mark, add shadows inside the production logo or change `CVHere` casing.
- The tagline is optional. The preferred current tagline is:
  **Build, improve and share your CV**.
- Load Inter in the website for the intended wordmark rendering. The SVG uses
  Segoe UI and Arial as fallbacks.

## Flutter web placement

Copy production assets into `web/assets/brand/`. Use `favicon-32.png` as a
fallback favicon and the 192/512 PNG files in `web/manifest.json`. Keep the SVG
mark available for high-density website rendering.
