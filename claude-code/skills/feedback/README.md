# skill feedback — the owner's feedback notes answered and marked read

> written by Lorisse 2026-11-10 · reviewed by the owner: 2026-11-28, ok

`/feedback` reads the notes the owner left with an app's feedback key (a picture of the window and his words, under the folder's `feedback/`), answers each in the folder's log, and marks it read. The owner types it, or the agent picks it on the words "check the feedbacks": the run is the same. `/method` reads the reader's summary line; a project carries its own copy of the reader.
What it promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words

- **a note**: `feedback/<stamp>.md` and its picture `<stamp>.png`: a title naming the screen, a review line, his words, `## State`, `## Last events`.
- **a stamp**: the moment the note was written, `YYYYMMDD-HHMMSS`, with `.2` for a second note in the same second.
- **unread**: a note whose review line ends `reviewed by the agent: not yet`; marking it read writes a date there.
- **the folder's log**: where the answers go: the newest file under `docs/sessions/` in a code repository, the day's section of `agent/<keeper>.md` in a data folder.
- **the digest**: more than two unread notes with pictures go first to one read-only agent, which says what each picture shows.

## The folder layout

```text
feedback/
├── SKILL.md                      the header (the reader, its one pre-approved call) and the steps of a run
└── scripts/
    ├── read_feedback.ps1         the reader: lists, sums up, marks read, archives
    └── test_read_feedback.ps1    the cases, over a temporary folder of made-up notes
```

## The flow

```text
/feedback ─▶ read_feedback.ps1 -Unread ─▶ the notes read (the digest first, past two) ─▶ two lines a note in the log
          ─▶ a decision or a pass item booked ─▶ read_feedback.ps1 -Mark <stamp> <date> ─▶ one table to the owner
```

1. **/feedback ─▶ read_feedback.ps1 -Unread**: given the folder the owner is in (`-Root`), never its own; one row a note: the stamp, unread or read, sent or not, the picture there or not, the screen, his first words.
2. **the notes read ─▶ the log**: each note's `.md` read whole, a picture opened only when the words need it; two lines a note: what it says, then what is decided or done.
3. **booked**: a decision as a `D<n>` in the session file, a piece of work as a pass item in the part's `next` in `status.yaml`, the stamp quoted.
4. **-Mark**: only the review line's field changes; the file's other bytes, its picture and every other note stay as they are.
5. **the first run of a month**: `-Archive` moves the notes read of a closed month, with their pictures, under `feedback/done/<yyyy-mm>/`.

## The API

- **the owner**: `/feedback`, or "check the feedbacks".
- **the agent**: `read_feedback.ps1 -Root <folder>` with `-Unread`, `-Mark <stamp> <date>`, `-Archive`.
- **the skill /method**: `read_feedback.ps1 -Root <folder> -Summary`.
- **a project of the method**: its own copy, `scripts/read_feedback.ps1`, placed by `claude-code/install/add-to-project.ps1`.

```text
powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/read_feedback.ps1" -Root <this folder> -Unread
powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/skills/feedback/scripts/test_read_feedback.ps1
```

## Chosen, not promised

The choices of this build, for whoever works on the code. The contract does not promise them: another choice can be made later without the contract changing.

- the folders read: `feedback/` under the root and, when it exists, `reports/_feedback/` (the bench tool's); the root only, never `done/`
- the note's title: `# Feedback <date> <time> · <screen>`; its review line: `> written by the owner <date> from <the app> · reviewed by the agent: <not yet | date>`
- a sent note: a `- sent: <time>` line under `## State`, written by the app
- the first words: sixty characters, cut with an ellipsis; a note with none reads `(no words: the picture only)`
- the summary line: `feedback: <n> notes, <m> unread, <k> sent`
- `-Mark` with no date: today; a bad stamp, an unknown one or a bad date: one line, nothing written
- a note's line breaks and byte order mark kept as they were when it is marked
- the digest agent: Opus, read-only, under 600 words a batch, the owner's words verbatim, at most three sentences a picture, no advice
- the reader always ends with exit 0: it is a report
