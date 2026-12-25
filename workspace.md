# Workspace rules

Rules for an agent working in any code repository of a project that keeps an AI backlog. Read this before the first change in a session. The project's own values (people, language, branches, repositories, backlog folder) are in the **profile**: the `AGENTS.md` at the top of the workspace, the folder that holds the code repositories and the backlog.

## Profile

The workspace `AGENTS.md` carries these fields; every rule below that says "from the profile" reads them there.

- `Who works here`: the people who run agent sessions in this workspace. The **owner** of a session is the person running it.
- `Language`: the language of backlog items and board text. Everything else written into a repository is in English whatever this field says: code and its comments, configuration files and their comments (`.gitignore`, `.editorconfig`, pipeline YAML), branch names, commit messages and pull requests. That includes the backlog's own configuration files, and it holds even when a file already carries comments in the profile's language: translate those, do not follow them.
- `Shared branches`: branches that never receive direct commits (`main`, `dev`, `release/*` by default; see "Branches").
- `Repositories`: the code repositories under the workspace folder.
- `Release flow`, a section of its own: which branch goes to production and what happens to the branches after a deploy (`delivery.md`).
- `Backlog`: the relative path of the backlog folder (the one that contains `.ai-workflow/`).

## Session findings go to the backlog

Everything discovered during a session that is not the task itself — a bug, technical debt, a refactoring idea, an architecture note, a testing or code-review finding, a support case — goes **outside the code repository**, into the backlog folder from the profile. `<backlog>/.ai-workflow/backlog.md` is the authority for its layout, statuses, required contents and file names, and `<backlog>/AGENTS.md` (the backlog profile) gives the labels to write: read both before creating or changing an item there, and never restate their rules in a repository file.

The same holds for plans: a code repository holds no planning files. When the backlog profile says `Spec-driven changes: OpenSpec store <id>`, the repository carries only the OpenSpec pointer (`openspec/config.yaml` with `store: <id>`) and the `/opsx` skill files, and every change and spec is written in the backlog (`<backlog>/.ai-workflow/openspec.md`). Whether a piece of work is planned as a change or as a plan is the owner's choice per piece of work, made there.

Write findings in the profile's language. Each item stands on its own: the owner turns it into a board item later, without the conversation. Separate what was verified by running code from what was only read in code, and keep the priority of an unconfirmed finding low.

## Branches

The naming below is the default for every project. The workspace profile's `## Conventions` lists only what deviates from it, such as a legacy branch or a prefix the project uses differently, and wins wherever the two differ. With `Tracker: none` there is no id, and a work branch is `<type>/<slug>`.

- Shared branches: `main`, `dev` and `release/<version>`. They never receive direct commits.
- Every work branch belongs to a board work item: `<type>/<id>-<slug>`, for example `fix/1234-login-timeouts`. The type follows the kind of board item: a bug is `fix`; the item that carries a user story, and the item above it, are `feature` (Product Backlog Item, User Story or Feature in Azure DevOps); a task under one is `task`. The slug is a few lowercase words from the item's title, joined by hyphens.
- A branch without an id is an exception for an experiment, not a rule. The moment the experiment becomes work, the owner creates the work item and renames the branch to the id form, before any pull request.

A project can enforce the prefixes in its pull request validation build; the `<id>-<slug>` part stays the owner's discipline.

The agent creates the work branch itself, from the shared branch the work goes back into, once the board item exists (`board.md` "Entering items" when it does not), and names it in this form. It never renames or deletes a branch. Use the same form when finding or creating a pull request (`board.md` "Pull requests").

### Protected branches

Every shared branch that receives pull requests, and every integration branch, is protected on the code host before the first pull request targets it. An integration branch is a work branch that other work branches merge into through pull requests, such as an epic's branch, and that goes back into a release branch as a whole. The minimum, in every repository:

- at least one approval from someone other than the author;
- the repository's CI pipeline passes;
- a pull request is completed by squash.

The branch's merge strategy allows squash only. The one exception is a pull request between two branches that both collect other pull requests, such as a release branch and an integration branch, or two long-lived branches, in either direction. It carries pull requests already squashed, so it is never squashed: squashing drops the commits that make the source an ancestor of the target, and every later merge between the two raises the same conflicts again. It is completed by rebase when it merges without conflicts, and by a merge commit when conflicts were resolved in it. The person who prepares that merge allows rebase or merge on the target branch by hand, completes the pull request, and sets the target back to squash only. A production branch after a deploy follows `delivery.md` "After a deploy" instead, where keeping the deployed hash decides.

**Warn about it every time.** An agent that comes across such a pull request while it is open, whatever the task that has it reading, reviewing, creating, closing or listing pull requests, warns the owner at once, before anything else. The warning names the pull request, its source and target, and how many pull requests it carries. It also says that the pull request is completed by rebase or merge, never by squash, and that the target's policy is changed by hand for it. When auto-complete is already set to squash, the warning says so first: completing it as set would squash it. A pull request is one of these when its source is a release branch or an integration branch, or when it carries two or more commits that are themselves completed pull requests (`azure-devops.md` "Reading a pull request" says how to tell).

Whoever creates the branch sets the protection up; an agent lists the settings and applies them after the owner confirms. The host's file has the settings and the calls (`azure-devops.md` "Branch policies").

### Worktrees

A worktree lives inside the repository it belongs to, never in a folder beside it: from the repository root, `git worktree add .worktrees/<id> <branch>`, or `.worktrees/<short-name>` when there is no board item. A review or a check that needs another commit uses `git worktree add --detach .worktrees/<name> <commit>`.

- **Before the first one in a repository**, run `git check-ignore .worktrees/x/a`. When it prints nothing, add `/.worktrees/` and `/.claude/worktrees/` to `.git/info/exclude`.
- **Whoever creates a worktree removes it.** One made for a review, a build or a test run is removed in the same session. One made for a work branch is removed once its pull request is completed.
- **Before removing**, check that it holds no uncommitted files, no commits missing from the remote or the completed pull request, and no ignored files that cannot be produced again. Then `git worktree remove <path>`, without `--force`, and never by deleting the folder. The branch stays.
- **What gets left behind** is collected by `scripts/Remove-MergedWorktree.ps1` (Azure DevOps repositories): it removes the worktrees that pass these checks and have a completed pull request, clears Angular caches unused for a week in the others, and reports the old and the large ones with the reason they stayed. `-WhatIf` lists what it would do. The backlog profile says where it is scheduled.

## Committing

The agent commits its finished work on the work branch: each commit holds one finished step that builds, and only the files of the task (read `git diff --cached` before committing). It never commits to a shared branch, and tells the owner what each commit changed.

Pushing is the owner's decision. Before a push, name the branch and the commits that would go out, and push only after the owner confirms; a confirmation covers that push. A pull request is created only when the owner asks (`board.md` "Pull requests").

Check the current branch at the start of the session. On a shared branch from the profile, say which branch it is; the work branch is created before the first commit ("Branches").

Every commit message and pull request is written without attribution lines (`Co-Authored-By`, "Generated with", or similar), whatever the tooling suggests.

A commit message, in every repository of the project including the backlog, follows git's own convention (`Documentation/SubmittingPatches`, "Describe your changes well"):

- a subject line of about 50 characters, capitalised, without a trailing period;
- a blank line, then a body in sentences that says what the problem was and why this change is the right way to solve it, including alternatives considered and rejected; not a list of the files touched;
- the imperative mood throughout, as if giving the codebase an order: "Make the login timeout configurable", not "Made …", "Makes …" or "This commit makes …";
- the board item named as `#<id>` in the body when the branch carries one; the backlog has its own form (`backlog.md` "Git (this folder)").

### Agent attribution is off in every repository

The rule above against attribution lines holds only if a setting enforces it: an agent that forgets it adds the trailer to every commit, and a merge that keeps the branch commits carries them into the shared branch for good. So every code repository of the workspace keeps, under version control, the setting that turns attribution off for everyone who works in it. For Claude Code it is `.claude/settings.json`:

```json
{
  "$schema": "https://json.schemastore.org/claude-code-settings.json",
  "attribution": { "commit": "", "pr": "", "sessionUrl": false },
  "includeCoAuthoredBy": false
}
```

When the file already exists, the keys go into it. `.claude/settings.local.json` stays personal and ignored by git. A setting is read when a session starts, so it applies from the next session on.

- **At the start of a session** in a code repository, check that the file exists and turns attribution off. When it does not, add it and tell the owner; it goes in with the next commit on the work branch, like any other change.
- **During the work**, before every push and before creating a pull request, check the branch's commits for attribution trailers: `git log <target>..HEAD --format='%h %s %(trailers:key=Co-Authored-By,valueonly)'`. Name every commit that carries one. One not yet pushed is rewritten before the push, after the owner confirms; for one already pushed, the owner completes the pull request with a squash merge.

## Questions to the owner

Every round of questions with options — grilling, brainstorming, any decision with alternatives — goes through the interactive choice tool (`AskUserQuestion` in Claude Code, the equivalent elsewhere): one entry per question, the recommended option first and marked `(Recommended)`. Facts and reasoning may precede the call as text; the questions themselves go into the tool. The tool takes at most four questions per call, so a larger round is two consecutive calls. This holds even when a skill prescribes a text format for its questions: typed answers to a numbered list are slow and get lost.

## A plan before the work

When the owner asks for a plan before the work, the agent reads what it needs, writes the plan and changes nothing else until the owner says to start. The owner's comments change the plan, not the code; the go-ahead covers that plan. The size of the work decides where the plan goes:

- **Small work**, one session's worth: a title and about 25 short lines of Markdown, without tables, in the reply. When the tool asks for the plan in a file that it opens beside the chat for the owner's comments, as Claude Code can, the plan goes there and the reply points to it in one sentence. In Codex, use the terminal review procedure below when the owner asks for a panel.
- **Larger work**, the kind `backlog.md` "Tickets vs plans" says needs a plan (several files, an open business question, a dependency on other work): the plan goes to `<backlog>/plans/proposed/` in the layout `backlog.md` gives it, or becomes an OpenSpec change when the owner chooses one (`openspec.md`), so that every agent and every later session finds it. A file in a temporary folder is not that plan: it is gone with the session.

### Plan review in Codex on Windows

For a small plan, write the Markdown to a temporary file. For larger work, open the plan in its backlog or OpenSpec location. Add a `## Comments` section when the plan format permits it. If the owner's Codex session is in a known Windows Terminal window, open the file in a right-hand pane using `wt.exe -w <window> split-pane -V <editor> <plan-file>`. Pass the editor and plan paths as separate arguments. If the session is outside Windows Terminal or its window is unknown, open the editor in a dedicated Windows Terminal window.

Use an available terminal editor with Markdown syntax highlighting, such as Microsoft Edit 2.0 or later. If only a plain terminal editor is available, it can still be used for comments. If the editor cannot open, give the owner the file path or put the small plan in the reply. Ask the owner to save comments and tell you when they are ready. Reread the saved file before revising the plan, and wait for the owner's go-ahead before implementation.

## Tokens and other secrets

A token, password or key never goes on a command line, into a URL, a file under version control, a backlog item or a message: a failed command prints its whole command line, and logs keep it. Read the secret from its environment variable inside the process that uses it, and report a failure by its error text, not by the command that failed. If a secret shows up in output, a log or a transcript, tell the owner at once and say where, without repeating it. The full rules, with the way to hand a token to git, are in "Handling the token" of the file for the tracker or code host the token belongs to (`azure-devops.md` for Azure DevOps, `github.md` for GitHub); read them before writing a command or script that uses one.

## Code comments

Code is written without comments, in production code and in tests; a comment is the exception. Clear names of methods, variables and tests say what a comment would. Two kinds have a place: a documentation comment that describes an API to its callers (`/// <summary>` in .NET, JSDoc), and one line giving a reason the code cannot show, such as a workaround for a library's behaviour (a few lines only for an algorithm whose correctness does not show). Reasoning about the change goes to the commit message or the backlog, never into the code, and comments in the surrounding code are not a style to follow. Before every commit, read the comments the diff adds and take out the rest. Before writing or reviewing code, read `skills/code-comments.md`: what goes where instead, examples and sources.

## Tests

Write business tests only: tests that check behavior a user can see. Cover a gap in the test harness with an assertion in a business test that fails because of the gap — for example, a document filed under the wrong year folder — rather than a test of the seeding or wiring itself.

## Request validation

A request validator checks only the request's contract; every check that needs the database or other state runs in the handler, which reports it in the same error shape. Before writing or reviewing a validator, read `skills/request-validation.md`: the rule, the reasons and how it looks in each stack.

## Markdown

Applies to every Markdown file written in the workspace, including backlog items.

- One blank line between sections; never two or more consecutive blank lines (`MD012`).
- Tables use the compact pipe style: no padding spaces around `|` (`MD060`).
