# libcosmic UI, animation, and build guidelines

Follow these patterns in every COSMIC / `libcosmic` desktop app or applet.

## Performance & Rendering Pitfalls

- **Never omit `"wgpu"` when using `default-features = false` on `libcosmic`**: without `"wgpu"`, `iced_renderer` compiles only `iced_tiny_skia` (100% CPU software rasterization), making full-size desktop windows sluggish on every scroll, hover, and animation. Enabling `"wgpu"` still keeps `tiny-skia` available in `iced_renderer` (`Fallback<iced_wgpu::Renderer, iced_tiny_skia::Renderer>`), so offscreen headless captures and unit tests can use `<Renderer as Headless>::new(Font::DEFAULT, Pixels(14.0), Some("tiny_skia"))` + `renderer.screenshot(...)` (which already returns RGBA).
- **Zero synchronous disk or network I/O in `view()` or `update()`**: never call `fs::read`, audio/image decoding, `Path::is_file()`, or blocking HTTP probes (`ureq`) inside `view()` or UI-thread `update()` handlers. Pre-populate caches asynchronously via `tokio::task::spawn_blocking` in `init()` or on input change, and keep `view()` lookups pure O(1) in-memory.
- **No dead animation triggers or gratuitous `continuous: true`**: never restart an `AnimScalar` on tab switches if `view()` doesn't read it (it forces ~14 wasted full-window redraws per click via `FrameDriver`), and never set `continuous: true` (60 Hz redraws) for slow background states like waiting on a local service to boot.
- **Cache `Canvas` geometry with `canvas::Cache<Renderer>`** in `Program::State` keyed by data/quantized-progress/size/theme so static waveforms or charts don't re-tessellate on every hover or scroll.
- **Avoid unnecessary `set_window_title` / `set_header_title` on every tab switch**: each call sends a Wayland `xdg_toplevel.set_title` IPC update.

## Animation & frame pacing

- **Drive animations with a zero-size `FrameDriver` widget on `RedrawRequested(now)`**, not `time::every(16ms)` or `window::frames()`. Place it at a stable tree index before conditional branches so widget diffing preserves state.
  - Return `Size::new(Length::Shrink, Length::Shrink)` from `Widget::size()` and `Node::new(Size::ZERO)` from `layout()`. Never return `Fixed(0.0)` because iced `Column::push` drops children whose `size_hint().is_void()`.
  - Deduplicate per `Instant` (`state.last_redraw != Some(*now)`) before publishing `AnimationFrame(*now)`.
  - Pass `deadline: Option<Instant>` (or `continuous: bool` for live playback/progress) and call `shell.request_redraw()` **only** when `continuous || *now < deadline` so settled animations schedule zero extra idle redraws (`RedrawRequest::Wait`).
- **Measure animated disclosures with a `MeasuredReveal` wrapper widget** instead of clamping to a hardcoded pixel height (`88.0 * t`), which breaks when text wraps or scales to 200% (WCAG 1.4.4) and snaps on settle.
  - Measure `child.layout(tree, renderer, limits)` naturally, return `Size::new(size.width, size.height * reveal.clamp(0.0, 1.0))` with clipping, and suppress `overlay()` while `reveal < 0.999`.
  - Apply hierarchical content opacity (`((reveal - 0.55) / 0.45).clamp(0.0, 1.0)`) so the container opens before content appears and content fades out before clipping reaches it.
- **Scale interruption duration proportionally to remaining distance**: on mid-flight retarget (`from -> to`), scale duration by `(to - from).abs().clamp(0.35, 1.0)`. Use asymmetric ease-in-out (`cubic-bezier(0.4, 0.0, 0.2, 1.0)`) for disclosures and smooth ease-out for reveals.
- **Keep continuous work animations tied to real async state**, never a fixed timer (e.g., spin refresh or pulse synthesis until the async task finishes).
- **Detect OS reduced-motion automatically** via `gsettings get org.gnome.desktop.interface enable-animations` with a 2 s `tokio::time::timeout` and `.kill_on_drop(true)` (defaulting to enabled if the schema is absent on pure COSMIC), while keeping an optional in-app override.

## Layout, controls, and robustness

- **Use `widget::flex_row` for pill/chip strips and action button groups** so narrow windows and 200% text scaling wrap cleanly without horizontal overflow.
- **Never switch controls to disabled styling during transient confirmations** (e.g., "Copied" / "Saved" feedback); keep the control interactive and preserve tooltips.
- **Guard in-flight async banner/header actions** (e.g., Retry, Sign-in, Start/Restart service) while an operation is running to prevent duplicate spawns.
- **Preserve outer corner radii during collapse** until `reveal <= 0.001` so corners never snap before a drawer finishes closing.
- **Bound every external subprocess** (`tokio::time::timeout` + `kill_on_drop(true)` or explicit `Drop` cleanup) so child processes never leak as orphans.

## Build, testing, and visual verification

- **Keep `[profile.dev.package."*"] opt-level = 3`** in `Cargo.toml`: CPU-rasterized dev builds (`tiny-skia`, `cosmic-text`, `resvg`) drop to ~14 fps (70 ms/frame) without it instead of 60 fps. Also set `[profile.dev] debug = "line-tables-only"` and `[profile.release] strip = true; lto = "thin"`.
- **Write deterministic unit tests for animations** anchoring `Instant` to motion start and exercising `FrameDriver` via `Shell` to assert `shell.redraw_request() == window::RedrawRequest::Wait` once settled, and verifying `MeasuredReveal` layout heights across `reveal ∈ {0.0, 0.5, 1.0}`.
- **Use Tier 1 offscreen RAM capture (`iced_tiny_skia`) for iterative UI & 60 fps motion checks** (`<Renderer as Headless>::new(..., Some("tiny_skia"))` + `renderer.screenshot(...)` which outputs RGBA). Escalate to Tier 2 (PipeWire `ScreenCast` v5 with `restore_token`) only for compositor-level Wayland verification.
