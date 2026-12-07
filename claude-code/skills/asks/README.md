# skill asks — how it is built

> written by Claude (Opus 5.5) 2026-11-10 · reviewed by the owner: 2026-11-28, ok

`/asks` reads the log of the permission prompts, groups them by kind, says why each prompted and proposes a rule per kind. This folder is the whole skill:

- `SKILL.md`: the header and the steps of a run. Nothing to run: it reads the logs.
- The log is written by the hook `claude-code/hooks/asks.ps1`, one file per machine under `me/logs/`; the rules it proposes go to `claude-code/lists/settings.user.json` or to the habit rules of `claude-code/skills/method/thread.md`, on the owner's word only.
- A list rule it proposes is in the shape that fires (exact, or `Tool(prefix *)`: a space, then one star last), the shape the lint holds every rule to, and carries one line naming another call the rule would let through, one the owner did not see in the log.

The agent may pick the skill itself on the owner's words "the asks"; typed or picked, the run is the same, and it changes nothing.
