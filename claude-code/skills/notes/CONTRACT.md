# skill notes — contract

> written by Lorisse 2026-11-10 · reviewed by the owner: 2026-11-28, ok

## 1. Role

The command `/notes`: the owner's notes in the documents of a repository are answered where the owner wrote them and acted on, for the owner of the setup.

## 2. Does and does not

Does:
- answers each note right under it, does what a thread's `// ok` agreed, edits a repository document a note asks to change
- dates a page's review line from a `// read` the owner left at its end

Does not:
- set or change a mark → the owner, with the reader's buttons
- write anything outside the repository it is typed in → nobody, by decision: a note asks only for its own page
- pick itself → nobody, by decision: it runs only when the owner types `/notes`
- choose a mark for the owner, or commit → nobody, by decision: the changes wait for the owner's `/save`

## 3. Depends on

Claude Code's skills; the review line (`method/review_line.md`).

## 4. The notes

We want every note of the owner's answered where the owner wrote it, and the owner's own words never lost. The clauses: an answer under each note (C-4.1), a thread done and removed (C-4.2), a page dated from its `// read` (C-4.3), a clone in any folder (C-4.4).

- **C-4.1** Each note gets an answer right under it, a `// agent: ` line, or one under the agent's name when the project's road file gives it one; the owner's note is never removed.
- **C-4.2** A thread whose last line is `// ok`, or any answered thread of a page the owner marked `ok`, is done as the answer proposed, then removed whole; no other thread is removed.
- **C-4.3** A page whose last line is `// read` gets today's date on its review line, the owner's mark kept, and the `// read` line removed.
- **C-4.4** The page calls no script and names no folder of a machine, the repository's files by their path in it; a clone in any folder runs with no line edited.

## 5. Behaviour

| Situation | Reaction |
|---|---|
| no new note, no ok, no read mark | one line, "nothing new" |
| a note asks for a change in a repository document | the edit is made, and the answer says so |
| a mark set with the reader's buttons | nothing to do: it is already in the page |

## 6. Wanted, not promised yet

none
