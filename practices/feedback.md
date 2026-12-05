# The in-app feedback

> written by the agent 2026-11-05 · reviewed by the owner: 2026-11-28, ok

An optional standard, for someone who wants the same feedback key in every app they build; nothing else of the method depends on it. Every app of the owner's carries it: the same key, the same files, the same `.md` shape, so one reader serves all. It is part of his stack: a screenshot saved and a note taken, for debugging and for telling the issue, in a floating window. A feedback is a fact about the app at that second, with the app's state: it replaces the question "what were you doing when it happened". Nothing leaves the PC. No new app of his without it.

## What it is

- One button and one key on every screen: a Feedback button in the header or the bar, and F8 anywhere (Ctrl+Shift+S is swallowed by the web view; in the extension, F8 inside a text editor stays VS Code's own).
- A screenshot of the app's own window, the panel out of it, and the operator's remark beside it.
- The app's internal state at that second, and its last ten events, so the reader knows where the operator stood without asking.
- App feedback for the developers, said on the file itself; never a note for a technician.

## The files

| File | What |
|---|---|
| `feedback/<YYYYMMDD-HHMMSS>.png` | the app's own window printed with Windows' own tools, the panel hidden for the frame; a black print falls back to a copy of the screen |
| `feedback/<YYYYMMDD-HHMMSS>.md` | the remark, the state, the last events; written even when the picture fails, with the reason |
| `.2`, `.3` … after the stem | a second capture in the same second; past `.99` refused |
| where | under the app's data folder (app: the data folder's root; the extension: the repository root) |
| in git | a data repository ignores `feedback/` on the owner's word; the extension asks once a session "ignore feedback/ in git?" and writes the line on his yes only |

## The `.md` shape

```markdown
# Feedback <date> <time> · <screen, document or view>

> written by the owner <date> from <the app> · reviewed by the agent: not yet

<the remark as typed; a line of his that starts with # is escaped, so State stays the one heading>

## State
- <key>: <value>

## Last events
- <time> <what happened>
```

## The State's lines

One `- key: value` line per fact. These five are every app's; each app adds its own lines, listed in its contract.

| Line | What |
|---|---|
| screen (or route, document, view) | where the operator stood |
| version | the app's version |
| data folder (or repository) | the root the app works in |
| screenshot | the PNG's name, or `none: <reason>` |
| sent | `- sent: <date> <time>`, the last line, written by Send |

`## Last events` is the last ten of the app's own activity, newest first (app: its Activity; the extension: its actions since it started); `- none` without.

## The panel

| Behaviour | Rule |
|---|---|
| not a modal | no overlay; the screen behind stays usable: read, scroll, click |
| at a corner | anchored (bottom right in the app, bottom left in the extension, where the toasts are right), dragged by its head, kept inside the window, its place remembered on this machine |
| a pill | − or Esc folds it to a pill "Feedback · n" (n the notes not sent yet); the pill opens it; × hides it; F8 opens or folds it |
| follows the operator | mounted once at the app's root: it stays across screens or tabs, with its notes and the draft |
| Snapshot (Capture in the extension) | the panel hides for a frame, the window is captured, the two files written, the panel comes back with the new note on top and the cursor in it |
| the session's notes | newest first, each with its thumbnail (kept in memory, never written), its time and its screen |
| editable until Send | an edit rewrites the remark, the State and the events kept (Enter saves, Shift+Enter breaks the line); Send writes the `sent` line and the note is read-only; a save after it is refused |
| Delete | removes both files after one confirmation, on its own button |
| a click outside | never cancels |

## The reader's side

- The agent reads the folder, `.md` first, the `.png` when the words need the picture.
- Each note gets an answer when the folder is read, on `/feedback`; a note that changes what is built becomes a decision (`D<n>`) in the project's session file then.
- The review line's `reviewed by the agent:` is the agent's to date: this line says the note was read, not that the owner reviewed a document.
- A note read and answered moves with its picture under `feedback/done/<yyyy-mm>/` once its month is closed (`read_feedback.ps1 -Archive`, run at the first `/feedback` of a month), so the folder's root holds the recent notes only, the ones the reader lists.
- The skill `/feedback` (`claude-code/skills/feedback/`, also picked on "check the feedbacks") runs that reading: the unread notes listed, each answered in the folder's log and marked read.

## What never goes in the file

| Never | Rule |
|---|---|
| a key | a word that starts as a key (`sk-`, `ghp_`, `github_pat_`, `AIza`, `pplx-` …) is written `<key>`, in the remark too |
| an address | a word that reads as a mail address is written `<address>` |
| a name the rules forbid | the company the owner works for, its products, his work account: never, in the remark or the State; a work project is named by its role |
| anything off the machine | no model, no network, no plugin, no download for the capture |

## Who carries it

| App | Where it is promised |
|---|---|
| the VS Code extension | its own repository's `CONTRACT.md` § 25, C-25.1 to C-25.9 |
| a new app of his | its contract, one section, the clauses above, from its first screen |
