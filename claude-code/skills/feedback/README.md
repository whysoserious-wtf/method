# skill feedback — how it is built

> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: 2026-11-28, ok

`/feedback` reads the notes the owner left with the feedback key (a picture and his words under `feedback/`), answers each in the folder's log, marks it read. This folder is the whole skill:

- `SKILL.md`: the header (its one allowed script, the feedback reader, called in this folder, `${CLAUDE_SKILL_DIR}/scripts/`) and the steps of a run. The run is given the folder the owner is in (`-Root`): the reader never takes it from its own place, so a clone in any folder runs with no line edited.
- `scripts/read_feedback.ps1`: the reader; its cases in `scripts/test_read_feedback.ps1` (the gate's feedback reader step). A project copies the reader to its own `scripts/` (`method/README.md`, "In a project") and runs `scripts/read_feedback.ps1`. Its clauses are this folder's own, in `CONTRACT.md`.

The agent may pick the skill herself on the owner's words "check the feedbacks"; typed or picked, the run is the same.
