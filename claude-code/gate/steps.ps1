<#
.SYNOPSIS
    The checks of Claude Code's half, listed for the repository's gate (method/gate/verify.ps1), which reads this
    file when it is there and runs these steps after the method's own.

.DESCRIPTION
    Dot-sourced by the gate, never run alone: it sets $toolSteps, each step made by the gate's New-Step in the shape
    of the method's own (a name, a script from the repository's root, its arguments, `<root>` standing for the
    repository the gate runs on, how its count is read, what it reads, -reads, and where it writes, -writes: the
    gate runs a step only when a file it reads changed, under -Changed, and never runs two steps whose places
    written meet side by side). In the list's order:
      1. claude-code/hooks/test_hooks.ps1        (every case of the hooks, whole: its sections share one made-up
                                                 folder, one session's markers and one log read by its last line,
                                                 so it is never sliced; red on a non-zero exit)
      2. claude-code/lists/check-settings.ps1    (the lint of claude-code/lists/settings.user.json; red on a
                                                 finding or a non-zero exit)
      3. claude-code/skills/feedback/scripts/test_read_feedback.ps1  (the feedback reader's cases over a
                                                 temporary folder; red on a non-zero exit)
      4. claude-code/tokens/test_tokens.ps1      (the token counter's cases over made-up transcripts and a made-up
                                                 pricing page under target/, never the network; red on a non-zero
                                                 exit)
      5. claude-code/tokens/test_spend_record.ps1  (the spend record's cases over made-up transcripts under
                                                 target/spend-test/; red on a non-zero exit)
      6. claude-code/skills/method/scripts/test_method.ps1  (the script of /method over a made-up folder under
                                                 target/method-test/, and no fixed folder in the five skills; red on
                                                 a non-zero exit)
      7. claude-code/skills/disk/scripts/test_disk.ps1  (the branches and worktrees over made-up repositories
                                                 under target/disk-test/: the report of disk.ps1, which removes
                                                 nothing, and the remover prune.ps1; red on a non-zero exit)
      8. claude-code/install/test_install.ps1    (the install run from this repository and from a copy in a
                                                 folder with a space, each into a made-up user folder under
                                                 target/install-test/, never ~/.claude, and the step that adds
                                                 Claude Code to a project; red on a non-zero exit)
      9. claude-code/lists/test_settings.ps1     (the lists' walk: the four copies of walk_sample.ps1 under
                                                 target/lists-walk/, each copy's own lint and the finding it names;
                                                 red on a non-zero exit)
    The hooks' cases write the user's markers folder (%LOCALAPPDATA%/method-grants, their own session's markers
    only, and they count the markers of the session ask-hooks there): no other step writes it.

.NOTES
    Windows PowerShell 5.1 compatible. Defines $toolSteps only; runs nothing.
#>

# What the lint reads, in the repository or in a copy of it: this half, the table, the owner's own folder, and every
# script, the rules naming scripts of both halves by their paths.
$linted = @('claude-code/', 'status.yaml', 'local/', '**/*.ps1')
# The install's cases also make projects with start/new-project.ps1, which reads the method's templates and checks.
$installed = $linted + @('start/new-project.ps1', 'start/project/', 'method/README.md', 'method/contract_spec.md', 'method/review_line.md', 'method/status_header.yaml', 'method/checks/')
$toolSteps = @(
    (New-Step 'hooks (test_hooks.ps1)' 'claude-code\hooks\test_hooks.ps1' @() 'hooks' '^hooks: ALL GREEN \((\d+) cases\)' 'cases' -reads @('claude-code/hooks/', 'claude-code/lists/settings.user.json', 'claude-code/skills/', 'status.yaml') -writes @('target/ask-hooks', 'target/hooks-copy', '%LOCALAPPDATA%/method-grants', '%TEMP%/hooks-test-*'))
    (New-Step 'settings lint (check-settings.ps1)' 'claude-code\lists\check-settings.ps1' @() 'settings' '^settings: (\d+) checks green' 'checks' -reads $linted -writes @())
    (New-Step 'feedback reader (test_read_feedback.ps1)' 'claude-code\skills\feedback\scripts\test_read_feedback.ps1' @() 'feedback reader' '^read_feedback: ALL GREEN \((\d+) checks\)' 'checks' -reads @('claude-code/skills/feedback/') -writes @('%TEMP%/read_feedback_*'))
    (New-Step 'tokens (test_tokens.ps1)' 'claude-code\tokens\test_tokens.ps1' @() 'tokens' '^tokens: ALL GREEN \((\d+) checks\)' 'checks' -reads @('claude-code/tokens/') -writes @('target/test_tokens-*'))
    (New-Step 'spend record (test_spend_record.ps1)' 'claude-code\tokens\test_spend_record.ps1' @() 'spend record' '^spend record: ALL GREEN \((\d+) cases\)' 'cases' -reads @('claude-code/tokens/') -writes @('target/spend-test'))
    (New-Step 'method (test_method.ps1)' 'claude-code\skills\method\scripts\test_method.ps1' @() 'method' '^method: ALL GREEN \((\d+) cases\)' 'cases' -reads @('claude-code/skills/', 'method/checks/') -writes @('target/method-test'))
    (New-Step 'disk (test_disk.ps1)' 'claude-code\skills\disk\scripts\test_disk.ps1' @('-Root', '<root>') 'disk' '^disk: ALL GREEN \((\d+) cases\)' 'cases' -reads @('claude-code/skills/') -writes @('target/disk-test'))
    (New-Step 'install (test_install.ps1)' 'claude-code\install\test_install.ps1' @() 'install' '^install: ALL GREEN \((\d+) cases\)' 'cases' -reads $installed -writes @('target/install-test'))
    (New-Step 'lists walk (test_settings.ps1)' 'claude-code\lists\test_settings.ps1' @() 'lists walk' '^lists walk: ALL GREEN \((\d+) cases\)' 'cases' -reads $linted -writes @('target/lists-walk', 'target/lists-test'))
)
