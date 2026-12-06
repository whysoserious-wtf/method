# tokens — Claude Code's token counter

> written by Claude (Opus 5.5) 2026-12-06 · reviewed by the owner: not yet

The scripts that read Claude Code's transcripts on this machine and write what this project's threads and passes ate, priced at the API's list prices, as two files the project page shows (`target/usage.json`, `target/passes.json`); and the spend record, one line a finished day. The page runs `usage.ps1` and `passes.ps1` first when this folder stands beside it; `/method` runs `spend_record.ps1`.
What it promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words

- **a transcript**: the file Claude Code writes for each session, one line a message, under `~/.claude/projects/<folder>/`, or under the folder `CLAUDE_CONFIG_DIR` names.
- **here**: a row of this repository or of one of its worktrees, by the transcript folder's name.
- **a pass**: a sub-agent's messages, read off its own transcript under `<session>/subagents/`.
- **the rates**: the API's list prices, one table in `rates.ps1`, between its two marker lines.
- **the spend record**: `me/logs/spend-<machine>.log`, one line a finished day, a day never written twice.

## The folder layout

```text
tokens/
├── rates.ps1             the prices and how a message is priced; dot-sourced by the two logs
├── usage.ps1             every message by day, project, model, thread or pass -> usage.tsv, usage.json
├── passes.ps1            every pass a thread launched, its minutes and tokens, priced -> passes.tsv, passes.json
├── update_rates.ps1      brings the prices in from the public pricing page; writes only with -Write
├── spend_record.ps1      runs usage.ps1, appends the finished days to the spend record
└── test_tokens.ps1, test_spend_record.ps1   the cases, over made-up transcripts under target/
```

## The flow

```text
transcripts ─▶ usage.ps1 / passes.ps1 (priced by rates.ps1) ─▶ target/usage.json, passes.json ─▶ the page
                     usage.ps1 ─▶ spend_record.ps1 ─▶ me/logs/spend-<machine>.log
pricing page ─▶ update_rates.ps1 ─▶ rates.ps1
```

1. **transcripts ─▶ usage.ps1**: each message counted once, its last line holding its final usage; a message found in two transcripts goes to the thread whose session it names.
2. **usage.ps1 / passes.ps1 ─▶ the files**: each row says whether it is here and whether it is a pass's; `usage.json` holds this project's messages by the minute, from which the page cuts its sessions.
3. **usage.ps1 ─▶ spend_record.ps1**: the finished days the record lacks, oldest first, each on one line.
4. **pricing page ─▶ rates.ps1**: one line a model, same, changed, new or gone; written whole or not at all.

## The API

- **the page** (`page/project_view.ps1`): `usage.ps1 -Quiet -Root <repository> -Out <folder>`, `passes.ps1` the same.
- **the skill /method**: `spend_record.ps1`.
- **the owner**: `update_rates.ps1`, then `-Write`.

```text
powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/tokens/usage.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/tokens/test_tokens.ps1
```

## Chosen, not promised

The choices of this build, for whoever works on the code. The contract does not promise them: another choice can be made later without the contract changing.

- the pricing page: `platform.claude.com/docs/en/about-claude/pricing.md`, its first table under "Model pricing"
- a tier "for prompts over ..." skipped, the tier "up to" kept
- the days `usage.ps1` prints by default: 10
- a file replaced whole: written to a `.tmp-` file beside it, then moved in its place
- after a write of the prices, the extension's copy of `rates.ps1` is made again in its own repository
