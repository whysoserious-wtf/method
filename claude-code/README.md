# claude-code — the method under Claude Code

> written by Lorisse 2026-10-25 · reviewed by the owner: 2026-12-08, ok

The method asks an agent to work under rules it cannot bend; this folder is those rules made real for one tool, Claude Code. It holds the lists of what runs, asks or is refused, the hooks the tool runs around every call, the skills the owner types, the token counter, and the install that puts them on a machine. It is for the person who installs it and wants fewer prompts with no fewer guards: what is safe runs, what is risky is refused before anyone sees it, and the few things that must be asked are asked once a session. What the method itself is: `start/entry_point.md`.

## The words

- **the lists**: the rules of what runs with no word, what asks and what is refused, installed as the user's Claude Code settings.
- **the hooks**: four scripts Claude Code runs around a call, which see what a rule cannot: a chained line, a file's row in the table, a read reaching a data folder, a prompt's kind.
- **the table**: a project's `status.yaml`, whose `edits` column (`open`, `auto`, `ask`, `locked`) says what an agent may change in each part.
- **a skill**: a page the agent follows when the owner types `/<name>`: `/method`, `/feedback`, `/notes`, `/asks`, `/disk`.
- **a grant**: the owner's yes to a kind of call, held for the rest of the session; a few kinds are never granted.
- **the plugin**: this folder read by Claude Code as a plugin, its skills and hooks loaded with no install.

## What is in it

- `lists/`: the user-level lists and their lint.
- `hooks/`: the shell hook, the edit guard, the read hook, the asks hook, and the grant of a pass's asks up front.
- `install/`: the install on a machine, and the step that adds Claude Code to a project of the method.
- `skills/`: the five skills, each with its three pages; `skills/README.md` walks through them.
- `tokens/`: the token counter and the spend record the project page shows.
- `agents.md`: who runs, where, and with what rights.
- `gate/steps.ps1`: the checks of this folder, run by the repository's gate after its own.
- `.claude-plugin/plugin.json`: the plugin's description.

## Where to start

1. Read `start/entry_point.md`: what the method is, and its first steps.
2. Make your copy: on GitHub, **Use this template** on the method's repository, keep it private, and clone it into any folder; no line is edited for the folder.
3. Rules of your own already on the machine: `powershell -NoProfile -ExecutionPolicy Bypass -File <your clone>/claude-code/install/sync-claude.ps1 -Adopt -Preview` names them, the same without `-Preview` keeps them in `settings.own.json` under your clone's `local/`, a file git never tracks; the install then carries them beside the lists.
4. Install once a machine, from your clone: `powershell -NoProfile -ExecutionPolicy Bypass -File <your clone>/claude-code/install/sync-claude.ps1` (forward slashes; the folder in double quotes when it holds a space). Say yes to its prompt; its last line is `installed -> ...`. Then reload the window once: the lists and the hooks are read at a session's start.
5. Open `~/.claude/settings.json`: the hooks under `hooks`, the lists under `permissions`, your own rules after the lists'. A rule of every clone changes in `claude-code/lists/settings.user.json`, a rule of yours in your `settings.own.json` under `local/`, then the install again; the installed copy is overwritten.
6. In a project of the method (`start/example-project/` is one), type `/method`: five lines, no question. To add Claude Code to a project of your own: `claude-code/install/add-to-project.ps1 -Path <the project>`.
7. To see the rules bite with nothing run: `claude-code/hooks/ask_hooks.ps1`. To read what prompted and why: `/asks`.
8. Without the install: `claude --plugin-dir <your clone>/claude-code` loads the skills and the hooks, in the Claude desktop app too; the lists stay yours to install. Taken from a marketplace, the plugin needs `METHOD_REPO` set to your clone. Your own rows (your repositories, data folders, key files) are in `claude-code/lists/settings.example-rows.json`, each with what to adapt in your `settings.own.json` under `local/`.
9. Then the first read: `method/contract_spec.md`, then one part's `README.md`, `CONTRACT.md`, `VALIDATION.md` (the page's, `page/`, say).
