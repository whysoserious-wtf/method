---
name: feedback
description: "Read the owner's feedback notes of this folder, answer each, mark them read (also on his words 'check the feedbacks')"
disable-model-invocation: false
allowed-tools:
  - Bash(powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/read_feedback.ps1" *)
  - PowerShell(powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/read_feedback.ps1" *)
---
> written by Lorisse 2026-11-10 · reviewed by the owner: not yet

Typed as `/feedback`, or picked by the agent when the owner says "check the feedbacks": the same run.

The owner's apps carry one feedback key (the stack's feedback standard): a picture of the window
and his remark, `feedback/<stamp>.png` and `.md` under a repository's root (an app that works in a repository)
or a data folder (the app). Run it in the folder he is in, in order, one shell command per call:
1. `powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/read_feedback.ps1" -Root <this folder> -Unread`
   (a project with its copy: `scripts/read_feedback.ps1`). One row per unread note: the stamp,
   sent or not, the picture there or not, the screen, his first words. None: say "nothing new", stop.
2. More than two unread notes with pictures: hand them first to one digest agent (Opus, read-only)
   with the list of `.md` and `.png` files; it returns, per note, the stamp and the screen, his
   words verbatim, what the picture shows that his words point at (at most three sentences: the
   element, its text as on screen, its place, what is visibly wrong), the state line, and which
   notes are questions; under 600 words a batch, no advice. Then read each note's `.md` whole (his
   words, `## State`, `## Last events`) and answer from the digest; open a `.png` yourself only
   when the digest leaves a doubt ("this", "here", a layout, a colour) and say so in the answer; a
   note marked `no picture` is read on its words and state. Two notes or fewer: read them
   yourself, the pictures only when the words need them.
3. Answer it in two lines where the folder keeps its log: in the code repository, the newest
   session file under `docs/sessions/`; in a data folder, `agent/<keeper>.md`'s day section. Line one: what the
   note says, the stamp and the screen named. Line two: what is decided or done.
4. When the note is a decision or a piece of work, write it as one: a `D<n>` in the session file,
   or a pass item in the part's `next` in `status.yaml`, the stamp quoted. A fix of a document
   of this repository I may make with the Edit tool, and say so.
5. Mark it read, after the answer is written:
   `... read_feedback.ps1 -Root <this folder> -Mark <stamp> <today>`. Only the review line's field
   changes; the script says what it wrote.
6. At the end, one table to the owner: stamp, screen, his words (short), the answer.

Never delete a note or its picture, never edit his words, never send anything (a `- sent:` line is
his, from the app). Ask nothing, unless a note is a question only he can answer: then one
sentence, after the table. Commit this repository on "/save"; a data folder's `agent/<keeper>.md`
follows that folder's own rules.
On the first `/feedback` of a month, run `... read_feedback.ps1 -Root <this folder> -Archive` once
(the notes read of a closed month move with their pictures under `feedback/done/<yyyy-mm>/`) and
say what moved.
