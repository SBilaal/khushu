# Issue tracker: Local Markdown

Issues and specifications (PRDs) for this repository live as Markdown files in `.scratch/`.

## Conventions

- One feature per directory: `.scratch/<feature-slug>/`.
- The feature specification is `.scratch/<feature-slug>/spec.md`.
- Implementation issues are one file per ticket at `.scratch/<feature-slug>/issues/<NN>-<slug>.md`, numbered from `01`.
- Triage state is a `Status:` line near the top of each issue file; see `triage-labels.md` for the role strings.
- Comments append under a `## Comments` heading.

Publishing a spec means creating its feature directory and `spec.md` file.
