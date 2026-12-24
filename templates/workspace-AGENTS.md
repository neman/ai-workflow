# AGENTS.md

Before the first change in any repository under this folder, read `<backlog>/.ai-workflow/workspace.md`: it says where session findings go, how branches and commit messages are named, who commits, how questions are asked and how tests and Markdown are written. If `<backlog>/.ai-workflow/` is empty, run `git submodule update --init` inside `<backlog>` first.

## Profile

<!-- Fill every field. `<backlog>` above and below is the relative path of the backlog folder, e.g. `ai-backlog`. -->

- Who works here: <names>
- Language: <language of backlog items and board text>
- Shared branches: <`main`, `dev`, `release/*` unless this project differs>
- Repositories: <one entry per code repository under this folder, with one line on what it is>
- Backlog: `<backlog>`

## Release flow

<!-- The options are in `<backlog>/.ai-workflow/delivery.md` "Release flow". Repositories that release the same way share a line. Delete the fields that do not apply. -->

- Work goes into: <`main`, `dev` or the current `release/*`; one line per group of repositories>
- Production from: <`main`, or `release/*` with production branch `prod`; one line per group of repositories>
- After a deploy: <`rebase, else replace`, `rebase, else merge` or `merge`>
- Hotfix: <`main`, or `prod` and the current release branch>
- Release names: <version number, date, or a list of names>
- Added policies: <what the team requires above the minimum, or `none`>

## Conventions

<!-- Only what deviates from `workspace.md` "Branches" and "Committing" (a legacy branch, a different mainline), plus conventions an agent cannot read from the repositories: version bumping, CI gates. Delete this section if nothing applies. -->
