# skill notes — contract

> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: 2026-11-28, ok

Human file; format: `method/contract_spec.md`. The part's stage is its row of `status.yaml`: in `design` its ids may still change; once the part has left `design` they are stable.

## 1. Role

The command `/notes`: the owner's notes in the documents of a repository are answered where he wrote them and acted on, for the owner of the setup.

## 2. Does and does not

- answers each note right under it, does what a thread's `// ok` agreed, edits a repository document a note asks to change
- dates a page's review line from a `// read` he left at its end

Does not:
- set or change a mark: the marks are his, with the reader's buttons
- write anything outside the repository it is typed in
- pick itself: it runs only when the owner types `/notes`

## 3. Depends on

Claude Code's skills; the review line (`method/review_line.md`).

## 4. The notes

We want every note of his answered where he wrote it, and his own words never lost.

- **C-4.1** Each note gets an answer right under it, a `// agent: ` line; his note is never removed.
- **C-4.2** A thread whose last line is `// ok`, or any answered thread of a page he marked `ok`, is done as the answer proposed, then removed whole; no other thread is removed.
- **C-4.3** A page whose last line is `// read` gets today's date on its review line, his mark kept, and the `// read` line removed.
- **C-4.4** The page calls no script and names no folder of a machine, the repository's files by their path in it; a clone in any folder runs with no line edited.

## 5. Behaviour

| Situation | Reaction |
|---|---|
| no new note, no ok, no read mark | one line, "nothing new" |
| a note asks for a change in a repository document | the edit is made, and the answer says so |
| a mark set with the reader's buttons | nothing to do: it is already in the page |

## 6. Non-goals

No mark chosen for him, no commit: the changes wait for the owner's `/save`.
