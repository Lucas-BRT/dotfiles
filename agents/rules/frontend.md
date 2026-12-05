# Frontend: visual verification before done

After any change to markup, CSS, assets or text that affects layout, verify the result visually at three widths before declaring the task done:

- Desktop: 1280 px
- Tablet: 820 px
- Mobile: 390 px

Run `~/.config/furnarius/bin/visual-check.sh index.html` (files or URLs; it uses headless Firefox, so do not conclude there is no browser because Chromium or Playwright are missing), then open the images and inspect them. If it fails, say the page was not visually verified.

Capture screenshots with a headless browser on a clean profile (so cached CSS does not hide problems) and look for broken layout, unwanted horizontal scroll and spacing problems at each width. Prefer relative, fluid units (`rem`, `clamp()`, `flex-wrap`) over fixed pixel sizes.
