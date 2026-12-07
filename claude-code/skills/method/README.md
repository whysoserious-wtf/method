# skill method — the start of a session, in one call

> written by Claude (Opus 5.5) 2026-11-28 · reviewed by the owner: not yet

`/method`, typed in Claude Code in any folder, prints what a session on a project of the method needs at its start, so the agent that leads the work knows where things stand before it answers. It reads the project, and nothing an agent keeps of its own. The owner calls it; nothing else does.
What it promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words

- **the open**: what `scripts/method.ps1` prints, block by block, then a size line.
- **a block**: one heading `## <name>` and its lines: pull, came in, table, state, reviews, gate.
- **the repository**: the copy of the method this skill belongs to, found from the script's own folder.
- **a reference page**: `builders.md` (a pass, a brief, a report) and `thread.md` (the rules while the session lives), read when their case comes.

## The folder layout

```text
method/
├── scripts/
│   ├── method.ps1      prints the open
│   ├── repo_root.ps1   how a script finds its repository from its own folder
│   └── test_method.ps1 its cases, over made-up folders under target/method-test/
├── builders.md         a pass: the worktree, the brief, the asks up front, the six fields
├── SKILL.md            the skill's header (its pre-approved call) and the steps of a start
└── thread.md           while the session lives: the notes, the shell, compaction, the asks, the tour
```

## The flow

```text
/method ─▶ SKILL.md step 1 ─▶ scripts/method.ps1 ─▶ the blocks, then the size ─▶ five lines to the owner
```

1. **/method ─▶ SKILL.md**: Claude Code finds the skill in the repository, or at user level through the install's junction.
2. **SKILL.md ─▶ method.ps1**: the agent's first call; the header pre-approves it, so it never prompts.
3. **method.ps1 ─▶ the blocks**: the pulls, the table of `status.yaml`, the first block of `docs/STATE.md`, the review report's and the feedback reader's summary lines, the gate's `target/gate.json`; a block that cannot be read is one line.
4. **the blocks ─▶ five lines**: what came in, where things stand, what waits for the owner, the asks, the next move.

## The API

- **the owner**: `/method`, `/method tour`.
- **the agent**: `scripts/method.ps1`, with `-Root <folder>` for another folder and `-NoPull` for no pull.

```text
powershell -NoProfile -ExecutionPolicy Bypass -File "${CLAUDE_SKILL_DIR}/scripts/method.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File <the repository>/claude-code/skills/method/scripts/test_method.ps1
```

## Chosen, not promised

The choices of this build, for whoever works on the code. The contract does not promise them: another choice can be made later without the contract changing.

- the table's clauses: split on `; `, the first kept, cut at 200 characters
- the other repositories to pull: `me/repositories.txt`, one folder a line, then ` | ` and its uses (`pull`)
- the scripts run: the review report `method/checks/check_reviews.ps1` and the spend record `claude-code/tokens/spend_record.ps1` of the repository this skill belongs to, the reader `scripts/read_feedback.ps1` of the `/feedback` skill beside it; the report and the reader given `-Root <the folder>`; one missing, one line says so; nothing of the folder read is run
- the spend block: only when the open is made for the skill's own repository; yesterday's line already there, the log is not read again
- the output: UTF-8, no colour, printed at once at the end
