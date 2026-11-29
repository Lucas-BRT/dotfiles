# Pin every version, and check for newer ones on a schedule

Pin every version (never `stable`, `latest` or a range) and keep a scheduled routine that reports newer versions and security advisories.

Pin every version that affects a build: toolchains (`rust-toolchain.toml`, `.nvmrc`), tools installed in CI or in an image (`cargo install --version`, `npm install pkg@x.y.z`), container tags (`rust:1.99.1`, not `rust:1`), CI action refs, and dependencies in the lockfile, so a build is the same on every machine and a new linter does not break old code.

Pinned must not mean forgotten. Every project also has a routine that looks for newer versions and security advisories on a schedule: Dependabot or Renovate, plus a small script or a weekly workflow for what they do not see (the toolchain, tools installed by hand, a version a dependency `ignore` pins on purpose, an `npm install` in a workflow, `cargo audit` on the lockfile). It reports what is behind as an issue or a pull request, and a version ignored on purpose is still reported. A bump is made on purpose, in a commit of its own, with the reason (a fix, an advisory, a feature needed); versions kept in several places (toolchain file, CI, image) move together.

**Scope:** this applies to whatever affects a build or delivery (crates, libraries, toolchains, images, CI/CD and the tools they install). Tools the user runs for personal use, such as MCP servers and agent skills, should be kept up to date and may use `latest`.
