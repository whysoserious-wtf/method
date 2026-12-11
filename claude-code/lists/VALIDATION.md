# lists — validation

> written by Lorisse 2026-10-24 · reviewed by the owner: not yet

This part is validated two ways:

- **By the gate**: the lint on the lists as they are, the everyday calls among its checks; the lint again on four copies made for the walk, one green and three with one thing wrong; and inside the install's cases, on a copy of the repository in a folder with a space. Promise by promise, it is in the table at the end.
- **By hand**: the steps below, in a terminal at the repository root. H-1 to H-4 run the lint of a copy under `target/lists-walk`, the same at each run; your real lists are never changed. H-5 alone needs a session of Claude Code.

## Before you start

1. In a terminal at the repository root, run `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`.
   - See: its last line, `ALL GREEN`, in about a quarter of an hour.
2. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File claude-code/lists/walk_sample.ps1`.
   - See: the path of the sample, the folder `target/lists-walk`. It holds four copies: `green`, `not-json`, `one-shell`, `wide-rule`.

## The lint, on the four copies

- [ ] **H-1** The lists as they are pass the lint.
  It proves C-4.3 to C-4.13 and C-4.15: the hooks wired and blocking on their failure, the kinds never granted named on both sides, every shell rule in the form that matches, the deny list's too, every allowed script on disk, no wide allow rule and none that installs, the layer's rows under `ask`, every everyday call with its verdict.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File target/lists-walk/green/claude-code/lists/check-settings.ps1`.
     - See: one line, `settings:`, a number, `checks green`.
- [ ] **H-2** A file that does not parse is one finding.
  It proves C-4.1 and C-4.5: a typo in the lists never reaches a machine, since a finding stops the install before it writes.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File target/lists-walk/not-json/claude-code/lists/check-settings.ps1`.
     - See: one line, `settings: not valid JSON:` then the parser's words.
- [ ] **H-3** A rule written for one shell only is refused.
  It proves C-4.2: an ask rule covers one tool only, so a Bash rule standing alone would let the same call through the other shell unasked.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File target/lists-walk/one-shell/claude-code/lists/check-settings.ps1`.
     - See: one line, `ask: Bash(node *) has no twin PowerShell(node *)`.
- [ ] **H-4** A wide rule cannot come back, and an everyday call that changes verdict is caught.
  It proves C-4.9 and C-4.11: one line added to the lists cannot reopen a door the prompts keep, and the calls of a normal session show at once which verdict a rule moves.
  1. In the terminal, run `powershell -NoProfile -ExecutionPolicy Bypass -File target/lists-walk/wide-rule/claude-code/lists/check-settings.ps1`.
     - See: two lines, `allow: Bash(npm run *) opens cargo or npm whole: move it to ask or narrow it`, then `everyday: wanted ask, got allow: Bash npm run dev`.

## In a real session

- [ ] **H-5** A script of the method runs from a code folder with no prompt.
  It proves C-4.7 and C-4.8: the rule naming that script is in the form that matches and the script is where the rule says. It is the one step that needs a session of Claude Code, with the lists installed.
  1. Open Claude Code in a code folder that is not this repository, and ask it to run exactly this line, with the full path of your clone in place of `<your clone>`, in forward slashes: `powershell -NoProfile -ExecutionPolicy Bypass -File <your clone>/method/checks/check_reviews.ps1`.
     - See: the script's output, with no permission prompt before it.

## For the gate: one row a promise

For the gate, which checks that each promise of the contract has one row here and that each step named exists, and for the agent; nothing here is yours to read. The steps above follow what you run; this table follows the contract.

| Clause | Automated | By hand |
|---|---|---|
| C-4.1 | the gate's lists walk step: 2 cases · output (the `not-json` copy's own lint: exit 1, the one line `settings: not valid JSON: …`, nothing else red) | H-2 |
| C-4.2 | the gate's lists walk step: 3 cases · output (the `one-shell` copy: both rules in the lists it was made from; its own lint exits 1; the one line `ask: Bash(node *) has no twin PowerShell(node *)`, nothing else red) | H-3 |
| C-4.3 | the gate's settings lint step (the wired lines count among the checks) | H-1 |
| C-4.4 | the gate's settings lint step; the gate's install step (the data folders' value cut, then a data folder named in no deny list, in a copy: the install fails, the lint names it; a data folder of the owner's own file named in no deny rule and no sentence, red; named in a hard-deny sentence of his own file, no finding; an open folder in no data folder of the lists, in a copy: the install fails, the lint names it; an open folder of his own file inside his data folder, with no deny rule of its own, no finding, installed with it; one of his in no data folder, red, named as his) | H-1 |
| C-4.5 | the gate's settings lint step | H-1, H-2 |
| C-4.6 | the gate's settings lint step | H-1 |
| C-4.7 | the gate's settings lint step (one check per shell rule of the allow and ask lists) | H-1, H-5 |
| C-4.8 | the gate's settings lint step (one check per script an allow rule names); the gate's install step (a rule of the owner's own file naming a script of a skill of his own under the user skills folder: there, no finding; not there, red, named with the path as written; a skill of this repository under the user skills folder looked for in the repository's skill folder, as before) | H-1, H-5 |
| C-4.9 | the gate's settings lint step (one check per shell rule of the allow list) | H-1, H-4 |
| C-4.10 | the gate's settings lint step (one check per row) | H-1 |
| C-4.11 | the gate's settings lint step (one check per everyday call, its verdict let through, asked or refused); the gate's install step (an own file whose push repositories leave the clone out, with a deny rule of his on an everyday call: the lint green, installed, his values written; the same own file and a rule cut from the lists themselves: red, the everyday call it flips named, nothing installed) | H-1, H-4 |
| C-4.12 | the gate's settings lint step (the source names no folder; one twin check per rule naming a skill's script; one check per script under `claude-code/skills/`; the everyday calls written for the checkout); the gate's install step (the install from this repository and from a copy in a folder with a space, each lint green on what it writes; a skill's script rule cut from the user skills folder, then from the repository: each time the lint names the rule left alone and its missing twin) | H-1 |
| C-4.13 | the gate's settings lint step: 16 checks · the check tried on rules made for it (6 caught, each install by its prefix and by a wider rule; 2 builds left alone), each install an ask rule on both shells (3), the everyday installs asked (5); plus one check per shell rule of the allow list | H-1 |
| C-4.14 | the gate's lists walk step: 21 cases · writes (5: the sample made twice, the same files and bytes, its last line the folder, the four copies there, the green one holding the lists to the byte), output (10: each copy's own lint as the walk types it, from the repository's root; the green one exit 0 and its one green line; each broken one exit 1 and only the findings read off its own lists, the wide rule's own line and each everyday call it moves), refused (6: its folder a junction, its target a junction with a folder there and without: refused each time, nothing removed or written through it) | H-1 to H-4 |
| C-4.15 | the gate's settings lint step: 6 checks · the check tried on rules made for it (4 dead rules caught: a star glued to `/`, to `C:\`, to `C:`, one in the middle of a path; 2 rules that fire left alone, an exact one and one ending on a space and a star); plus one check per shell rule of the deny list | H-1 |
| C-4.16 | the gate's lists walk step: 4 cases · refused (a copy made a git repository under `target/`: its README and the logs' placeholder in the index, the lint green; an own file added to the index, the lint red with the one line naming it; taken out again, green); the gate's settings lint step (one check on this repository's index) | — |

## Run log

| Date | Who | Steps | Verdict | Notes |
|---|---|---|---|---|
