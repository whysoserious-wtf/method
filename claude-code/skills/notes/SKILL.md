---
name: notes
description: "Check the owner's notes and okays in the documents, answer each, act"
disable-model-invocation: true
---
> written by Lorisse 2026-11-10 · reviewed by the owner: not yet

The owner annotates a document in the file itself: a `// ` line outside a code fence is a
note, `// ok` under an answer is his go. His read of a page is its review line: the date and
the mark (read, to rework, ok) he sets with the reader's buttons, and there is
nothing to do for those. `// read` as a page's last line is the by-hand way to say he read
it. In the repository you are in, one shell command per call:

1. Find his notes: search the `.md` files for a line starting with `// ` and for ` // ` after
   a line's text, outside code fences. A note with no answer of yours under it is new; a
   thread whose last line is `// ok` is his go. A line under any other name than yours is a
   person's note, never an answer.
2. For each new note, act, then answer right under it as a `// agent: ` line, one thread
   (his note, the answer; he removes the thread when he is done). When the project's road file
   (`road.yaml`, else `docs/road.yaml`) gives you a name under its key `agent:`, you write
   under that name, `// <that name>: `, in place of `agent`. When the note asks for a
   change in a document of the repository, make the edit and say so in the answer. Never
   remove his note.
3. For each thread ending in `// ok`: do what the answer proposed if it is not done yet, then
   remove the whole thread. The same for every answered thread of a page he marked `ok`: his
   ok on the page covers them. Those are the two cases where a thread is removed.
4. For a page whose last line is `// read`: set its review line to
   `reviewed by the owner: <today>`, his mark left as it is, and remove the `// read` line.
   The date is his act, written for him.
5. One line in the reply per note handled, the file and the heading named.
6. A part whose three documents now carry his ok and whose walk is green in its run log: move
   its row of `status.yaml` to `validated`, and say so.

Answer in one line per note, per okay and per read mark, then "nothing new" when there is
none. The repository's changes wait for the owner's `/save`.
