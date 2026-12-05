# skill feedback — contract

> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: 2026-11-28, ok

Human file; format: `method/contract_spec.md`. The part's stage is its row of `status.yaml`: in `design` its ids may still change; once the part has left `design` they are stable.

## 1. Role

The command `/feedback`: in the folder the owner is in, his unread feedback notes are read, answered and marked read, for the owner of the setup on Windows.

## 2. Does and does not

- lists the unread notes, reads each (the picture when the words need it), answers it in the folder's log, marks it read
- turns a note that is a decision or a piece of work into one, and ends on one table

Does not:
- delete a note or its picture, edit his words, or send anything → the owner, from the app
- read a picture when his words are enough, or hand two notes or fewer to another agent

## 3. Depends on

Windows PowerShell 5.1, Claude Code's skills, the feedback reader in this folder (`scripts/read_feedback.ps1`). The notes in the feedback standard's shape.

## 4. The run

We want every note he leaves answered once, read in order, and nothing of his changed.

- **C-4.1** The run starts with the unread notes, one row each (stamp, sent or not, picture or not, screen, his first words); with none it says "nothing new" and stops.
- **C-4.2** A note is answered in two lines in the folder's log (what it says with its stamp and screen, then what is decided or done) before it is marked read.
- **C-4.3** Marking a note read changes its review line's field only: his words, its picture and every other note stay byte for byte.
- **C-4.4** A stamp or a date that does not read is refused, and nothing is written.
- **C-4.5** On the first run of a month, the notes read in a closed month move with their pictures under `feedback/done/<yyyy-mm>/`; an unread note and the current month's stay.
- **C-4.6** The run ends on one table: stamp, screen, his words short, the answer; a question only he can answer is one sentence after it.
- **C-4.7** The page calls its scripts in its own folder; a clone in any folder runs with no line edited: the reader is given the folder the owner is in and never takes it from its own place.

## 5. Behaviour

| Situation | Reaction |
|---|---|
| more than two unread notes with pictures | one read-only digest agent describes them first; the agent answers from its digest |
| a folder without `feedback/` | the reader says so in one line, zero notes |
| the owner says "check the feedbacks" | The agent picks the skill; the run is the one typed |

## 6. Non-goals

No send, no delete, no rewrite of his words: the run answers and marks, the owner decides.
