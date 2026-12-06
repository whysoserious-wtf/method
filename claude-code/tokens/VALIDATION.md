# tokens — validation

> written by Claude (Opus 5.5) 2026-12-06 · reviewed by the owner: not yet

| Last run | Where it stands | Waiting on |
|---|---|---|
| never | no step walked yet | your walk of H-1 |

This part is validated two ways:

- **By the gate**: the counter's cases (`claude-code/tokens/test_tokens.ps1`), over made-up transcripts, a made-up pricing page and a copy of the prices, never the network; and the spend record's (`claude-code/tokens/test_spend_record.ps1`), over made-up transcripts under `target/spend-test/`. Promise by promise, it is in the table at the end.
- **By hand**: the step below, in a terminal at the repository root, on a copy of the prices under `target/tokens-walk/`, made again before each walk. It needs the network: the one read of the pricing page.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`, in about a quarter of an hour.
2. In the terminal, run `New-Item -ItemType Directory -Force target/tokens-walk`.
   - See: the folder `tokens-walk` listed.
3. In the terminal, run `Copy-Item -Force claude-code/tokens/rates.ps1 target/tokens-walk/rates.ps1`.
   - See: the prompt again: the copy is the file the steps read and write.

## The prices, in the terminal

- [ ] **H-1** The prices come from the pricing page, shown before they are written.
  It proves C-4.3, C-4.5, C-4.6 and C-4.8: a price is read off the page, never typed, and you see what changes before anything is written.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/tokens/update_rates.ps1 -RatesFile target/tokens-walk/rates.ps1`.
     - See: one line a model (`same`, `changed` with the old rate then the new, `new`, `gone`), and a last line saying how many would change and to run with `-Write`.
  2. In the terminal, run the same command with `-Write` at its end.
     - See: the same lines, then that the table is written.
  3. In the terminal, run `git status --short claude-code/tokens/rates.ps1`.
     - See: the prompt again, the real table of prices untouched.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the agent; nothing here is yours to read. The kinds: **input**, what it reads; **output**, what it prints or writes in its data; **writes**, what it changes in a file; **fixtures**, made-up transcripts under `target/`.

| Clause | What is checked | Automated | By hand |
|---|---|---|---|
| C-4.1 | this project's messages and its worktree's, its passes, a project with none, a message counted once, the transcripts' folder its setting names, a transcript held skipped and counted, nothing written in the repository read | 7 checks · output and writes | — |
| C-4.2 | a pass told from the thread, a pass priced by each message's own model, the minutes of the thread and the passes apart | 3 checks · output | — |
| C-4.3 | a transcript's model reduced to its key, each model at its own price, a cache write by its kind | 5 checks · output | H-1 |
| C-4.4 | an unpriced model at $0, named in the output and the data | 4 checks · output | — |
| C-4.5 | same, changed, gone, new, unpriced; the count; a price's digits; nothing written | 5 checks · output | H-1 |
| C-4.6 | the two marker lines, only the table and the day written, a second write changing nothing | 3 checks · writes | H-1 |
| C-4.7 | each refusal, the file left byte for byte | 8 checks · input | — |
| C-4.8 | the lowest tier taken, the models gone kept and priced | 3 checks · writes | H-1 |
| C-4.9 | the finished days written oldest first, today left out, a second run adding nothing, a new day added at the end, a day written kept as it is, an unpriced model at $0, the record's default place | 9 cases · writes and fixtures | — |

## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
