# Roadmap

An overview written from `tickets.md`. It never holds a decision the table does not. Rules for rows, epics and releases are in `ticket-setup.md`.

## Releases

- **0.1.0** — the first release. Its rows are the ones with Release `0.1.0` in `tickets.md`. It is ready when every one of them is `completed` or `dropped`, and `docs/release-checklist.md` passes.

0.1.0 also holds every row for a design the mockups settle. Designs not yet drawn, such as the app tour, the hidden orb view, other apps, support links and the logo redesign, are in `future-ideas.md` until they are drawn and approved. The README and product page rows are also in 0.1.0.

Rows with an empty Release are not tied to a version yet.

## Epics

- **code-health** — code, logs and docs say and do what they claim. Most of the pre-release review fixes are here.
- **visual-fidelity** — the app looks and reads as the design system and mockups specify.
- **sign-in-policy** — when a download uses a browser sign-in, and what the app says when it cannot. Rows are added when the design is written.
- **product-page** — the product site in `site-src/`, designed in [docs/superpowers/specs/2026-12-27-product-page-design.md](docs/superpowers/specs/2026-12-27-product-page-design.md) and [docs/superpowers/specs/2026-12-27-site-pages-design.md](docs/superpowers/specs/2026-12-27-site-pages-design.md).
- **test-suite** — what the unit, plugin and shell tests protect for the app as a whole. Spec: `docs/superpowers/specs/2026-11-17-media-grabber-phase-25-test-suite-review-design.md`.
- **grab-details** — what a grab will save, and opening the saved file.
- **profile** — who makes the app, and the other work shown there.
- **agent-guardrails** — shared rules, checks and short output for AI agents writing code. Spec: `docs/superpowers/specs/2026-11-26-ai-guardrails-design.md`.

## History

Phases 1 to 22 shipped. Their specs and plans are in `docs/superpowers/specs/` and `docs/superpowers/plans/`, with finished ones in the `archived/` folders. Distant ideas with no ticket yet are in `future-ideas.md`.
