# The cut — what stays in the method, what leaves

> written by Lorisse 2026-12-05 · reviewed by the owner: not yet

The method must stand alone: its rules, its checks and its gate work with any agent, on any project. This repository also holds what one tool needs, Claude Code: guards, permission lists, skills, an installer. This page says where each thing goes. Nothing moves before the owner's ok on it; it is removed once the cut is done.

## The one choice to make

**One repository with two halves** (what this page proposes), or two repositories.

- One repository: the folder of the method holds nothing that knows which agent runs; a folder named **claude-code** holds everything one tool needs. One clone, one gate, one installer. A reader who uses another agent ignores one folder.
- Two repositories: the method is alone in its own. The Claude Code side then depends on it, with its own gate, and each change that touches both is made twice.

The proposal is one repository. It can be split later without redoing the work; the opposite is not true.

## After the cut

```
README.md   LICENSE   status.yaml
method/        the rules and the checks that hold a project to them
start/         the first page to read, and the example project
page/          the project page: the table, the gate, what waits for a read
practices/     ways of working that are not the method
claude-code/   what Claude Code needs to work by the method
```

## Where each thing goes

| Today | After | Why |
|---|---|---|
| `method/contract_spec.md`, `method/review_line.md`, `method/status_header.yaml`, the checks and the gate | stay in the method's folder | they are the method |
| `method/hooks` | **claude-code**, its guards | guards written for one tool |
| `hooks` at the root, and the plugin's folder | **claude-code**, as that tool's plugin | the same guards, in the shape the tool loads |
| `lists` | **claude-code**, its lists | permission lists of one tool |
| `install` | **claude-code**, except the script that starts a new project, which goes to **start** | putting things on a machine is the tool's; starting a project is the method's |
| `skills` and the copies under `.claude` | **claude-code**, its skills, once | two copies of the same skills today |
| `agents.md` | **claude-code** | it lists who runs under which tool |
| `kit/entry_point.md`, `kit/example-project` | **start** | "kit" says nothing to a newcomer |
| `kit/README.md`, the placeholders, `briefs`, `me` | removed from this repository | they served the export from the workshop, which ends |
| `method/design_review.md`, `method/feedback.md` | **practices** | how a screen is reviewed and how an app takes feedback: useful, not the method |
| `page` | stays; its panel on what a session cost moves to **claude-code** | the page reads the table and the gate; the cost is read from one tool's files |

## What changes with it

- **This repository becomes the master.** The workshop stops exporting into it and follows it as any project does: it copies the pieces, and the copies check says when it is behind.
- **The names that came from the workshop go**: the setting that names this repository's folder takes the method's name, and so does every place a page or a script still says where it came from.
- **A project carries the review line** as it carries the contract spec: copied, and known to the copies check.
- **Every contract takes the new format** of `method/contract_spec.md`: no header line, no section of non-goals, the owner and the agent named in every clause.
- **The second copy of the skills is gone**, and with it the last places that still say an old stage word.

## The order

1. The owner reads this page and corrects it.
2. A first pass moves the folders and mends every path, script and page that names one; the gate is green.
3. A second pass does the names, the review line as a copied piece, and the contracts' format; the gate is green.
4. The workshop is turned to follow this repository. The owner checks it on his machine.
5. The method takes its next revision, declared by the owner, and the repository is pushed.

## What it does not do

- It changes no rule of the method and no check's behaviour.
- It deletes nothing of the owner's: what leaves this repository still lives in the workshop's history.
- It does not touch the projects that follow the method; they are ported one by one, after.
