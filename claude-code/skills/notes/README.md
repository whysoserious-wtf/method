# skill notes — the owner's notes in the pages answered in place and acted on

> written by Lorisse 2026-11-10 · reviewed by the owner: 2026-11-28, ok

`/notes`, typed by the owner in Claude Code, acts on the notes he left in the documents of the repository it is typed in: it answers each under it, makes the edit a note asks for, carries out a thread he okayed, and dates a page he marked read by hand. Only the owner calls it: it edits pages, so the agent never picks it itself.
What it promises: `CONTRACT.md`. How that is checked: `VALIDATION.md`.

## The words

- **a note**: a line starting with `// `, or the same mark after a line's text and a space, outside a code fence, in a `.md` page.
- **an answer**: the agent's `// agent: ` line right under the note; the note and its answer are one thread. When the project's road file (`road.yaml`, else `docs/road.yaml`) gives the agent a name under its key `agent:`, the agent writes under that name, `// <that name>: `; a line under any other name is a person's note.
- **an ok**: `// ok` under an answer, his go; his `ok` mark on a page covers every answered thread in it.
- **a read mark**: `// read` as a page's last line, the by-hand way to say he read it.
- **the review line**: the line under a page's title holding his date and mark, which the reader's buttons set with no run of this skill.

## The folder layout

```text
notes/
└── SKILL.md    the header and the steps of a run; nothing to run, no script
```

## The flow

```text
/notes ─▶ the .md pages searched ─▶ a new note ─▶ acted on, answered under it
                                 ─▶ a thread okayed ─▶ done, the thread removed
                                 ─▶ a page marked read ─▶ its review line dated
                                 ─▶ one line a note in the reply
```

1. **/notes ─▶ the pages searched**: every `.md` of the repository it is typed in, one shell command a call; a note with no answer of the agent's under it is new.
2. **a new note ─▶ answered**: the edit it asks for is made and said in the answer; his note is never removed.
3. **a thread okayed ─▶ removed**: a thread whose last line is `// ok`: what the answer proposed is done if it is not yet, then the whole thread goes; the same for the answered threads of a page he marked `ok`.
4. **a page marked read ─▶ dated**: a page whose last line is `// read`: its review line says `reviewed by the owner: <today>`, his mark left as it is, and the `// read` line goes.
5. **the reply**: one line a note, an ok and a read mark, the file and the heading named; "nothing new" when there is none.

## The API

- **the owner**: `/notes`.

```text
/notes, typed in Claude Code in the repository
powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1
```

## Chosen, not promised

The choices of this build, for whoever works on the code. The contract does not promise them: another choice can be made later without the contract changing.

- the answer's prefix: `// agent: `, or `// <name>: ` with the road file's `agent:` name
- the skill's header: `disable-model-invocation: true`
- a part whose three pages carry his ok and whose walk is green in its run log: its row of `status.yaml` moved to `validated`, and said
- nothing written outside the repository; its changes wait for the owner's `/save`
- the skill has no test of its own: the gate's method step checks its pages
