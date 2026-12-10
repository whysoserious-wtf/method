# local

This folder holds what belongs to this copy and this machine, never to the method itself: `logs/`, where the hooks write one line per permission prompt and the spend record one line per day, and the owner's list of repositories, `repositories.txt`, when he writes one.

`settings.own.json` holds the owner's own rules, when he has some: the shape of a settings file, with only `permissions` (`allow`, `ask`, `deny`) and `env`. The install merges them into the lists and the lint holds them to the same checks; the hooks read his data folders, the repositories he may push and his documentation hosts there first. `sync-claude.ps1 -Adopt` fills it from the settings a machine already has.

git never tracks a file here but this page and `logs/.gitkeep`: the lint is red on any other, so his rules never reach a public repository.
