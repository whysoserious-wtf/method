# page — contract

> written by the agent 2026-11-20 · reviewed by the owner: not yet

## 1. Role

This part makes the project page: the dashboard the owner opens from the side bar's "Project page" row, or in a browser. One script reads the repository and writes that page as one file; it says where the repository stands, what waits for the owner, what it costs and what comes next.

## 2. Does and does not

Does:
- reads the repository and Claude Code's transcripts, and writes one page and its data under `target/`
- keeps the spend record, one line a finished day, under `me/logs/`

Does not:
- run the gate → `method/gate`
- show a document's text → the extension's reader
- list every page to read → the extension's side bar; the page lists only the agent's pick
- reach the network, save one read of the public pricing page when the prices are updated → nobody, by decision: the page is one file that needs no network
- run a server, or a script after the page is written → nobody, by decision: the page is made once and read

## 3. Depends on

Windows PowerShell 5.1, git; the placeholders file the owner names for the public copy; the review check of the method; the transcripts under `~/.claude/projects` when the machine has them; the API's public pricing page, only when the prices are updated. Nothing else.

## 4. The page tells the truth and touches nothing

The owner trusts the page only if it is made from the repository as it is and leaves the repository as it was. The clauses: nothing changed in the repository (C-4.1), no watched name on the public copy (C-4.2), the agent's own folder never shown (C-4.3), what the page cannot know said in words (C-4.4, C-4.5), nothing of the repository run (C-4.6), one file with no network (C-4.7), a walk on a sample made for it (C-4.8).

- **C-4.1** The generation writes under `target/` only, or under the folder named when it is run. Each file is written whole or not at all: two runs at once both end with whole files.
- **C-4.2** The page is made of the repository's own words: commit messages, the table's lines, the passes' names. The owner's own page shows them as they are. The public copy does not: a name on the owner's watch list is replaced by its placeholder before that copy is written, and one still there stops it: the word and its place are named, nothing is written.
- **C-4.3** the agent's own folder, `me/`, never appears on the page: not its notes, not its pages. Only its lines are counted in the tree.
- **C-4.4** A check or a token log that fails is said on the page in words, with the date of the figures still shown. A failure is never drawn as a number. A transcript that cannot be opened is skipped and counted in one line.
- **C-4.5** A row of `status.yaml` the page cannot read is named on the page by its line. No row is dropped in silence.
- **C-4.6** The generation runs no script of the repository it reads. The review check it runs is its own.
- **C-4.7** The page is one file with no network. It draws inside the extension's tab as it does in a browser, and every colour is a token of the shared stylesheet.
- **C-4.8** The walk has a repository of its own. One script of this folder, named in the README, makes, under `target/`, a small made-up repository that holds every state a step of the validation shows (a part in test, one whose pages changed since their mark, one never read, a family, a parked part, a row not ours, a step run, one to run again and one never run, a road with its moves, its pick and its target, some weeks of code in several kinds with a hidden folder and a path not ours, a few days of tokens), and makes its page. It is the same at each run, whatever the day and whatever the real repository holds, so a step reads the same any day; the walk reads and changes that sample only, never the real repository.

## 5. What waits for the owner's read

The owner reads what the method's review report says waits, and the page adds no judgement of its own. The clauses: the review report the one judge (C-5.1), the agent's pick (C-5.2), the two groups without a pick (C-5.3).

- **C-5.1** A page is on the owner's list when the method's review report says it is "never read", "changed" or "answered", and for no other reason. The page runs that report and shows it; it judges no page itself. What each word means is the method's to say (its contract, the review report).
- **C-5.2** The "pick" is the pages worth the owner's read now, written by hand by the agent in the road file, each a page and its reason, ten at most, never computed. A page the owner marked since, unchanged, is done and not counted. An "answered" page is listed on top even when the pick does not name it.
- **C-5.3** Without a pick, the pages to read are counted in two groups. First: a page reworked since the owner marked it "to rework", an "answered" page, and a contract in which the report says a clause changed. Then the rest.

## 6. The parts and where they stand

The table is the list of the parts, and the page shows each as its pages and its run log say. The clauses: a row is a part (C-6.1), a part's pages in the side bar's states (C-6.2), its stages reached or not (C-6.3), the steps owed from the run log (C-6.4, C-6.5), a parked part and a row not ours kept quiet (C-6.6), a family of parts folded into one row (C-6.7).

- **C-6.1** Every row of `status.yaml` is one part on the page, and only the rows: a folder without a row is not shown. A row is read whatever its quotes, its comment or its indent. The parts are listed by stage, in the order a part lives through them (design, test, validated, released, parked), a part with a contract before one without, then in the table's own order. A row dated before the last commit under its path is said "older than the code", both dates given: the agent's to refresh, never a page for the owner to read.
- **C-6.2** A part's three pages show the states of the extension's side bar, in its colours and signs: ok, read, changed since the owner's mark, never read, to rework, reworked. Its validation page shows its run instead when it has steps and a run log: nothing run, some steps run, every step run, a step to run again, a step failed.
- **C-6.3** Desk, bench and locked are shown reached or not. Desk is reached when the three pages are ok and the run log holds a dated row; bench and locked come from the row's stage and its `edits`.
- **C-6.4** The steps a part "owes" are the steps by hand of its validation page with no good run in its run log. A row of the log names its steps as all, a range or a list; its verdict judges them by the method's words for a good run and for a failure. A word the method does not give is "unknown" and shown as such, never guessed. A step's latest judged row counts.
- **C-6.5** A step is "to run again" when it was run good and its own words changed after the day of that run. A step that failed says so with its date. An owed step that waits on something says on what.
- **C-6.6** A "parked" part, and a row "not ours" (no stage, `edits: ask`: code that is not the project's own), stay quiet: they count in no figure, owe nothing, and sit folded at the end.
- **C-6.7** Parts that live together are one row, a "family". The page guesses it: three or more parts under one folder, named after the folder; and inside a folder, three or more parts whose names start alike (`axs_…`), named after that start. A part's row in the table may say its family in one word (`family:`), or `none` to stay out of any, and that word wins over the guess. Each cell of a family is the state of the member that most needs the owner; its numbers are their sums; a click unfolds it; resting on it says why it folded and the word that changes it.

## 7. The code over time

The owner sees how the code grows, counted in the project's own kinds, with nothing mixed in or dropped in silence. The clauses: the kinds (C-7.1), the code not the project's and what is hidden, named apart (C-7.2), a kind switched off kept (C-7.3), where the chart starts and its pace (C-7.4), the agent's target (C-7.5).

- **C-7.1** The "kinds" are the project's own when its road file lists them (`areas:`, each a name and its file patterns, the first match wins); else a default list (rust, c, front, docs, yaml, scripts), with `other` last for the rest. Never counted: what git ignores, the worktrees, `target/`, `node_modules/`, `dist/`, the lock files. A file whose lines mean nothing (a picture, a recording, an archive, an office file, a firmware image, a data dump) counts no line. The tree today and its weeks count the same files.
- **C-7.2** The paths "not ours" leave every kind; their lines are one figure named apart, with each path. A project may hide kinds and folders in its road file; what is hidden is named with its lines. A hide key the page cannot read hides nothing and is named.
- **C-7.3** A kind the owner switches off leaves the chart and the total, stays in the legend struck through, and is named as off. The kinds off and the range chosen are kept for the project by the browser; without that storage the page works the same.
- **C-7.4** The chart of the code since the start begins at the first week that holds real lines, whatever the date of the first commit. Beside this week's change it says the mean per week and per month since that week. What the tree is made of today is one bar by kind, in view under the chart.
- **C-7.5** The "target" is the agent's: one date, one number of lines and one sentence, written by hand in the road file (`target:`), never computed. The chart draws it as a dashed line from today to that date, on a fifth of its width at most. Without a target the chart ends today, and no pace is drawn in its place.

## 8. The tokens and their prices

The owner sees what the project costs, at the API's list prices, and never a silent zero. The clauses: this project's tokens (C-8.1), the passes priced with their thread (C-8.2), the one table of prices (C-8.3), a model with no price named (C-8.4), the prices' update that shows first (C-8.5), writes on the owner's word (C-8.6), refuses a page it cannot read whole (C-8.7) and keeps a model that left (C-8.8), the three figures (C-8.9), the two readings (C-8.10), the sessions (C-8.11), the spend record (C-8.12).

- **C-8.1** The tokens are this project's: the messages of the threads opened in this repository or in one of its worktrees. A message found in two transcripts is counted once. A project with no transcript on this machine says so in one line.
- **C-8.2** A pass's messages count for the thread that launched it, in the passes' layer. A pass is priced from its own transcript, by the same kinds of tokens and the same prices as its day: the passes of a day never cost more than the day. A pass whose transcript is not on the machine says "no record".
- **C-8.3** The prices are written once, in `rates.ps1`, and both token logs price with them. No price is typed by hand, and the file says the day they were read. A cache write is priced by its kind, five-minute or one-hour.
- **C-8.4** A model the table does not price is counted at $0 and named: one line in the logs' output, a warning on the page.
- **C-8.5** Run without a word, the prices' update reads the pricing page and says, one line a model, whether its prices are the same, changed (the old then the new), new, or gone; then how many would change. It writes nothing.
- **C-8.6** With `-Write`, the table of prices and the day they were read change, and nothing else in the file. The file is written whole or not at all. A second write the same day changes nothing more.
- **C-8.7** A pricing page not in its shape is refused: no answer, the table not found, a price that is not a number, a model it cannot name, two rows for one model, fewer than five models. The update says which in one line, ends in failure, and leaves the file byte for byte as it was. A price is never guessed.
- **C-8.8** A model gone from the pricing page keeps its last price, in a group of its own, so a past transcript is still priced. A model priced in tiers takes its lowest tier, and the file says so.
- **C-8.9** Three figures head the tokens: today, the last seven days, and since the project's first day, each in dollars, with the input, the output and the cache read apart.
- **C-8.10** The tokens over time are read two ways, by one switch: the agent's thread and its passes, or by model. Another switch gives dollars or tokens; in tokens each layer is its share of the tokens, not of the dollars.
- **C-8.11** A "session" is a stretch of work with no pause over an hour: the agent's thread and the passes launched in it, counted together. The sessions are listed newest first, each with its subject, how many passes, the passes' dollars, the thread's and the two together; a session unfolds into its passes. The subject is the one the agent wrote for it in the road file (`sessions:`), each with a day and an hour: it goes to the session that holds that hour, else to the nearest one within an hour; two subjects for one session are both shown. A session without one takes the names of its passes.
- **C-8.12** A spend record keeps one line a finished day: the day's dollars at list prices, in all and by model, and how they split between the main thread and its passes. A day once written is never rewritten.

## 9. The screens

Each screen has one job, and the page remembers where the owner was; how a screen is drawn is decided on the canvas and described in the README, not promised here. The clauses: the head (C-9.1), the Dashboard (C-9.2), Parts (C-9.3), Growth and tokens (C-9.4), the road (C-9.5), the tabs and the address (C-9.6).

- **C-9.1** The head, above every tab, opens with the agent's eye, the mark the extension wears, drawn in the page itself, then says the project's name, the gate's last run as it was recorded (green and when; red and the check that failed; or that it never ran), the branch and whether it is pushed, and when the page was made. The project's name and the agent's are the road file's when it gives them; else the folder's name, and the agent. Inside a host that can refresh the page there is a refresh control, and on Parts, under a page that changed, a link to what changed, which the host opens; in a browser there is neither, and no error.
- **C-9.2** The Dashboard is what opens. From the top: the parts' table; then the agent's pick, one list of what is the owner's to do, the owner's moves first (decide, walk, merge, as the agent wrote them in the road file, never computed), then the pages to read; beside it, the road.
- **C-9.3** Parts shows one part at a time, and opens with the one next thing for the owner there: a picked page not done, else an "answered" page, else a step to walk again (one that failed, then one to run again), else its first step never run, else nothing. A part's next is read there and nowhere else.
- **C-9.4** Growth and tokens shows the code over time and the tokens over time, each in ranges the owner chooses.
- **C-9.5** The road sits on the Dashboard as the agent wrote it in the road file: the step under way, two next, two later, one line each; everything done on one line.
- **C-9.6** The page has three tabs: Dashboard, Parts, Growth and tokens. The tab and the part the owner chose are in the page's address, so a reload opens them again. An address without them, or of a tab the page does not have, opens the Dashboard.

## 10. The app's status page (the owner's only)

none

## 11. Behaviour

| Situation | Reaction |
|---|---|
| the review check is not there | the pages' states are said unknown; never "nothing to read" |
| token data from before the thread and its passes were told apart | one layer, named "this project" |
| a row without `what`, `last` or `next` | no line under the name; "nothing said" or "nothing next" |
| no `now:` in the road file | Your move says nothing is written |
| a pick entry whose file is missing, in `me/`, named twice or past the tenth | left out of the pick, named in one line of the generation's output |
| every page of the pick done | its heading says none is left |
| a part with no validation page, no step or no run log | it owes no step and says which is missing |
| a part in the page's address that the table has no row for | Parts opens on the first part that owes something |
| a kind's line in the road file that cannot be read | that kind left out, named in the note under the tree's bar |
| no record of the hour of the owner's mark (another machine, no extension) | the end of that day is taken: a change the same afternoon is not seen |

## 12. Wanted, not promised yet

- decided on the canvas, to build next: the Dashboard as the parts, then the pick and the road side by side; the agent's target on the code chart; the sessions by subject; the tokens by model; a family guessed from the parts' names and corrected by one word in the table
- the code over time by part (a crate, a library), beside the view by kind
- the tokens spent on each part: a pass's tokens to the parts its commit touched; the thread's only roughly, by the subject of its session
- "See what changed" opening the extension's view of the changes (today it opens the page): the extension's side
