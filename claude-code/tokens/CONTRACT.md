# tokens — contract

> written by Claude (Opus 5.5) 2026-12-06 · reviewed by the owner: not yet

## 1. Role

The token counter of Claude Code, on a Windows machine with Windows PowerShell 5.1: it reads the transcripts Claude Code keeps on the machine, counts this project's tokens and its passes', prices them at the API's list prices, and keeps the spend record of each finished day, for the project page and for the owner.

## 2. Does and does not

Does:
- reads Claude Code's transcripts, and writes this project's tokens and passes, priced, under `target/`
- keeps the spend record, one line a finished day, under `me/logs/`
- brings the API's list prices in from the public pricing page, on the owner's word

Does not:
- show the tokens → `page`, which runs the counter first when it stands beside it
- read the transcripts of another tool → nobody, by decision: each tool keeps its own; another tool needs its own counter
- reach the network but for the one read of the public pricing page when the prices are updated → nobody, by decision: the counting needs no network

## 3. Depends on

Windows PowerShell 5.1, git; the transcripts under `~/.claude/projects` when the machine has them; the API's public pricing page, only when the prices are updated. Nothing else.

## 4. The tokens and their prices

The owner sees what the project costs, at the API's list prices, and never a silent zero. The clauses: this project's tokens (C-4.1), the passes priced with their thread (C-4.2), the one table of prices (C-4.3), a model with no price named (C-4.4), the prices' update that shows first (C-4.5), writes on the owner's word (C-4.6), refuses a page it cannot read whole (C-4.7) and keeps a model that left (C-4.8), the spend record (C-4.9).

- **C-4.1** The tokens are this project's: the messages of the threads opened in this repository or in one of its worktrees. A message found in two transcripts is counted once. A project with no transcript on this machine says so in one line.
- **C-4.2** A pass's messages count for the thread that launched it, in the passes' layer. A pass is priced from its own transcript, by the same kinds of tokens and the same prices as its day: the passes of a day never cost more than the day. A pass whose transcript is not on the machine says "no record".
- **C-4.3** The prices are written once, in `rates.ps1`, and both token logs price with them. No price is typed by hand, and the file says the day they were read. A cache write is priced by its kind, five-minute or one-hour.
- **C-4.4** A model the table does not price is counted at $0 and named: one line in the logs' output, a warning on the page.
- **C-4.5** Run without a word, the prices' update reads the pricing page and says, one line a model, whether its prices are the same, changed (the old then the new), new, or gone; then how many would change. It writes nothing.
- **C-4.6** With `-Write`, the table of prices and the day they were read change, and nothing else in the file. The file is written whole or not at all. A second write the same day changes nothing more.
- **C-4.7** A pricing page not in its shape is refused: no answer, the table not found, a price that is not a number, a model it cannot name, two rows for one model, fewer than five models. The update says which in one line, ends in failure, and leaves the file byte for byte as it was. A price is never guessed.
- **C-4.8** A model gone from the pricing page keeps its last price, in a group of its own, so a past transcript is still priced. A model priced in tiers takes its lowest tier, and the file says so.
- **C-4.9** A spend record keeps one line a finished day: the day's dollars at list prices, in all and by model, and how they split between the main thread and its passes. A day once written is never rewritten.

## 5. Behaviour

| Situation | Reaction |
|---|---|
| a machine with no transcript of Claude Code | the counter's files say there is none, and the page says so in one line |
| a transcript that Claude Code holds open | skipped and counted in one line; the count goes on |

## 6. Wanted, not promised yet

none
