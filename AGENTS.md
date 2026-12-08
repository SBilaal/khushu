## Agent skills

### Issue tracker

Issues and specifications live as local Markdown files under `.scratch/`. See `docs/agents/issue-tracker.md`.

### Triage labels

The repository uses the default five-role triage vocabulary. See `docs/agents/triage-labels.md`.

### Domain docs

This is a single-context repository. Read the root `CONTEXT.md`, when present, and relevant ADRs in `docs/adr/` before changing a domain area. See `docs/agents/domain.md`.

### Visual design

The Khushu' Design System bundle and `Khushu Mockups 4.html` are the visual authority (their location is recorded in the guideline). Before changing UI, read `docs/design/earthbound-visual-guideline.md`, which holds the product rules and the recorded Flutter adaptations (contrast, 48 px touch targets, guest chrome, history provenance). Build screens from the shared primitives in `lib/app/widgets/`.
