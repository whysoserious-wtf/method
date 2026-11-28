# skill notes — how it is built

> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: 2026-11-28, ok

`/notes` acts on the owner's notes in the documents of the repository it is typed in: the `// ` lines, the `// ok` under an answer, a `// read` left at a page's end. This folder is the whole skill:

- `SKILL.md`: the header and the steps of a run. Nothing to run: it searches the pages, answers under each note, edits a document when a note asks it, removes a thread on his ok.

It reads and writes nothing outside the repository. The marks he sets with the reader's buttons are already in the pages and need no run.

It runs only when typed: it edits pages, so the agent never picks it itself.
