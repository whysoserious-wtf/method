# skill feedback — contract

> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: 2026-11-28, ok

## 1. Role

The command `/feedback`: in the folder the owner is in, the owner's unread feedback notes are read, answered and marked read, for the owner of the setup on Windows.

## 2. Does and does not

Does:
- lists the unread notes, reads each (the picture when the words need it), answers it in the folder's log, marks it read
- turns a note that is a decision or a piece of work into one, and ends on one table

Does not:
- delete a note or its picture, edit the owner's words, or send anything → the owner, from the app
- read a picture when the owner's words are enough, or hand two notes or fewer to another agent → nobody, by decision: a picture or a second agent costs more than the note needs
- rewrite the owner's words or decide for the owner → nobody, by decision: the run answers and marks, the owner decides

## 3. Depends on

Windows PowerShell 5.1, Claude Code's skills, the feedback reader in this folder (`scripts/read_feedback.ps1`). The notes in the feedback standard's shape.

## 4. The run

We want every note the owner leaves answered once, read in order, and nothing of the owner's changed. The clauses: the unread notes first (C-4.1), an answer before the mark (C-4.2), the mark changes one field (C-4.3), a stamp that does not read (C-4.4), a closed month moved (C-4.5), the closing table (C-4.6), a clone in any folder (C-4.7).

- **C-4.1** The run starts with the unread notes, one row each (stamp, sent or not, picture or not, screen, the owner's first words); with none it says "nothing new" and stops.
- **C-4.2** A note is answered in two lines in the folder's log (what it says with its stamp and screen, then what is decided or done) before it is marked read.
- **C-4.3** Marking a note read changes its review line's field only: the owner's words, its picture and every other note stay byte for byte.
- **C-4.4** A stamp or a date that does not read is refused, and nothing is written.
- **C-4.5** On the first run of a month, the notes read in a closed month move with their pictures under `feedback/done/<yyyy-mm>/`; an unread note and the current month's stay.
- **C-4.6** The run ends on one table: stamp, screen, the owner's words short, the answer; a question only the owner can answer is one sentence after it.
- **C-4.7** The page calls its scripts in its own folder; a clone in any folder runs with no line edited: the reader is given the folder the owner is in and never takes it from its own place.

## 5. Behaviour

| Situation | Reaction |
|---|---|
| more than two unread notes with pictures | one read-only digest agent describes them first; the agent answers from its digest |
| a folder without `feedback/` | the reader says so in one line, zero notes |
| the owner says "check the feedbacks" | The agent picks the skill; the run is the one typed |

## 6. Wanted, not promised yet

none
