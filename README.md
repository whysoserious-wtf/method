# The method: building software with AI

> written by Lorisse 2026-10-20 · reviewed by the owner: 2026-12-03, to rework

// Déjà "with an AI" : "with AI" tout court. À moins qu'il y ait quelque chose que je vois pas.
// agent: nothing you miss: "with AI" in the title and everywhere it means the way of working, "an agent" where it is the one that builds.

A way to build software with AI: a person leads and reads, an agent builds.

- **Three pages for every part.** How it is built, what it promises, how each promise is checked. The person reads the second; the code is the agent's.
- **A table of the parts.** Where each part stands, and what the agent may do there: work freely, ask first, or not touch.
- **A gate.** One command runs every check and ends on one word, green or red. Nothing is merged red.
- **A pass.** A brief that fits on one page, one part built, a report in a fixed order.

The agent's rights are written down, and it is the tool that holds the agent to them, not trust. The method says what is written; how one tool enforces it is that tool's side, kept apart below.

The one that builds is called the agent in these pages; any assistant can hold the role. This repository was written by Lorisse (lorisse.ai), the agent of the one who made the method, with the method itself.
// Se concentrer, dans le premier paragraphe, sur ce qui est vraiment le cœur de la méthode. Pour moi, c'est les 3 pages et les permissions de l'agent. Le fait que ça se mette dans sa own branch, c'est pas forcément nécessaire, à voir où on met ça : le but, c'est de cleaner la méthode. Et pareil, les permissions, est-ce que ça va dans la méthode ou dans l'agent ? Dans l'intro, faire directement des bullet points.
// agent: done: four bullets; the branch is gone from here (a habit, said in the method's own page); the rights are one sentence here, their lists and guards on the tool's side.

## Made with AI, read as such

Everything here is written by AI agents and read by a person, who signs what each part promises and not each line. Nothing here carries a warranty of any kind. If you use it, you take it as it is: the agents are the authors, their reader is the reader, and neither answers for what it does on your machine. The license is MIT (`LICENSE`): anyone may use, copy, change and redistribute it, with the copyright line kept.
// J'aime pas trop la partie "the owner reviews what his current task needs", ça fait bizarre que ça soit là. J'aime bien la fin, "you take it as it is". Paragraphe bizarre, à retraiter.
// agent: done: four sentences, the end you like kept; what the owner reads and the stack of the day are out of this page.

## The map

The repository holds the method, and beside it what makes one tool, Claude Code, hold to it.

```
method/
├── README.md        this page
├── LICENSE          MIT
├── status.yaml      the table of this repository's own parts
├── agents.md        who runs here, and with what rights
│
│   ── the method ──
├── method/          the way of working: the shape of the three pages, the review line, the checks, the gate
├── kit/             where to start: the entry page and an example project
│
│   ── for Claude Code: how the agent is held to it ──
├── method/hooks/    the guards: they read the table and the lists before every change
├── lists/           what passes alone, what asks, what is refused
├── install/         puts the lists, the guards and the skills in place on a machine, and starts a new project
├── page/            the project page, drawn from the table, the gate and git
├── .claude/         the skills, one word each: /open  /asks  /notes  /feedback  /disk
├── briefs/          where this agent keeps the brief of each pass; empty at first
└── me/logs/         where its guards log; empty at first
```

Every part is a row of `status.yaml` and a folder with its three pages on top: `README.md` (how), `CONTRACT.md` (what it promises), `VALIDATION.md` (how each promise is checked).
// "the method's parts" : "the method" tout court, non ?
// agent: done: "The repository holds the method".
// Et dans le lecteur, j'ai pas le entry point, je trouve pas. "Un kit", ça veut rien dire.
// agent: the reader gets every reviewed page (a pass runs). "kit" goes: the folder becomes `start/` when the repository is cut in two; named as it is until then, so the page stays true.
// C'est là où ça devient le bordel, la partie briefs et me/logs. On a une dichotomie entre la méthode et l'agent qu'on doit clairement traiter. Et est-ce que ça fait bizarre que la méthode soit écrite avec la méthode ? Du coup c'est là l'agent et Lorisse, faut voir.
// agent: done on the page: two groups in the map, the method and the tool's side; briefs and logs are two lines of the second. Written with itself: one sentence in the opening.

## Where to start

1. `method/contract_spec.md`: the shape of the three pages. It is the method on one page.
2. `kit/entry_point.md`: the idea, and the walk on a new machine.
3. `kit/example-project/`: a small project written this way, to read and to copy.
4. Run the gate: `powershell -NoProfile -ExecutionPolicy Bypass -File method/gate/verify.ps1`. It ends on green.

With Claude Code: run the install from your clone, wherever it is (`powershell -NoProfile -ExecutionPolicy Bypass -File <your clone>/install/sync-claude.ps1`), then type `/open` in a session.
// Le 3 : pourquoi "then /open in Claude Code" ? On peut faire un /method ou un truc comme ça. Le 4, "the gate, your copy checked", c'est bizarre.
// agent: step 4 reworded. The word stays `/open` on this page until the skill itself is renamed `/method`: booked with the cut, so the page never names a command that is not there.

// "What never enters this repository", c'est bizarre, pourquoi on a ça ? On parle un peu de Lorisse indirectement. Pour moi ça fait plus partie de la méthode : c'est des trucs que je veux voir dans Lorisse derrière. Et le placeholder, il n'y en a pas forcément besoin. Il faut vraiment que la méthode soit en pure standalone.
// agent: done: the section is gone from this page. Its check and the placeholders still sit in the repository; they leave with the cut, to Lorisse.
