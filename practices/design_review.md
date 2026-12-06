# The canvas review

> written by the agent 2026-11-05 · reviewed by the owner: not yet

How a screen or a page is designed with the owner before it is built. It is a standard of the owner's stack: no screen or page is built without a round on the canvas first, and a standard he named is not a preference to re-ask.

## The canvas

- A Design canvas (an Artifact of the Design type), one per screen or page.
- One artboard per state of the screen: the page at rest, a search typed, the next screen, the page with a grown catalog.
- Real data on every artboard: today's runs, the real references, the real descriptions. Never placeholder text: the owner reviews the screen as the operator will see it.
- The stickies sit beside the element they talk about, each opening with "the …" naming it. Never a list of questions in a corner.
- Every sticky is bullet points: easier to read.
- Five colours, no more; the legend is one gray sticky.

## The colours

Synced with the roles of the project page's stylesheet (`page/lorisse.css`), one added for the canvas.

| Colour | On a sticky | The stylesheet's role |
|---|---|---|
| blue | decided and drawn | ok, selection, primary |
| orange | a question for the owner, not settled | attention, running |
| pink | a disagreement, or a risk | error |
| purple | booked for a later pass, not drawn | none: added for the canvas |
| gray | information: what changed in this version, an answer to a comment, the legend | none: the muted text |

The stylesheet's yellow-green (a warning) and its verdict green are not sticky colours: a sticky never says pass or fail.

## A round

| Step | Who | What |
|---|---|---|
| 1 | The agent | draws the artboards with real data, places the stickies, sends the canvas link |
| 2 | the owner | answers as comments on the canvas, one per sticky, short ("ok", "rows, …") |
| 3 | The agent | a comment sent to the agent is answered in its thread; every other answer lands on a gray sticky of the next version, beside what it changed |
| 4 | The agent | the round is logged as a decision (`D<n>`) in the project's session file the same hour, with the canvas link; an idea not for now goes purple on the canvas and one line in the row's `next` |
| 5 | both | the next version, until no orange and no pink sticky is left |

A round ends when every sticky is blue, purple or gray. Then the build.

## What the builder's brief takes from the canvas

| From the canvas | Into the brief |
|---|---|
| the blue stickies | the clauses and the by-hand steps: what is drawn is what is promised |
| the artboards | the states the screen must show, with the real data they show |
| the purple stickies | the contract's "Wanted, not promised yet", nothing in the code |
| a pink sticky, settled | the decision and its `D` number; an unsettled one stops the brief |
| the gray stickies | nothing: the record stays on the canvas and in the session file |
| the canvas link | the brief's head, beside the session file's decision |

## Until the better one

The process stands until the owner names a better one; a change to it is a revision of the method (`README.md` § The revisions), never the choice of one pass.
