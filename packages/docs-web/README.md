# Span documentation (Next.js, TypeScript, React static export)

This website directly adapts the actual Apache-2.0 HeroUI v3 Next.js documentation source at commit ce26c59bbf674e0c54ae48342c4068bc4c158d49. The original docs layout, catalog grouping/filter, component card and preview frame, notebook grid, sidebar, page/TOC, and compact action code are adapted from upstream. Individual sources retain exact file URLs and modifications; see root NOTICE.

The web previews are actual upstream open-source React demos (37 source files, covering 39 Span families); five native-only families use clearly labeled independent React web reference demos. No HeroUI logos, Pro assets, videos, or external media are incorporated. The preview is intentionally React only. **No Flutter web app, iframe, runtime, WASM or asset build is part of this website.** The displayed usage code is real, separate Flutter, SwiftUI and Kotlin Compose code from the Span source branches. The native demos are not simulated in the browser.

The cloud CI builds the Next.js static export, captures dark/light thumbnails in Chromium from the real web demos, then tests navigation, search, code tabs and clipboard in Chromium. Deploy the entire `out/` directory at the site's root, including `_next/` and `previews/`.
