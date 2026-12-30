# Delivery

Rules for the branches a project releases from: which branch goes to production, where a hotfix goes, and how the branches are brought in line after a deploy. Read this before preparing a production release, before a hotfix, and after a deploy; the steps of a production release are in `skills/deploy-to-production.md`. The calls are in the code host's file (`azure-devops.md`, `github.md`); branch names, protection and squash are in `workspace.md` "Branches".

## Release flow

The flow differs from project to project, so the workspace `AGENTS.md` names it in a `## Release flow` section. `INIT.md` asks for it. When the section is missing, ask the owner with the options below and offer to add it; do not guess the flow from branch names.

| Field | Options |
|---|---|
| `Work goes into` | per repository: `main`, `dev`, or the current `release/*`; work branches are cut from it and their pull requests target it |
| `Production from` | per repository: `main`, or `release/*` with a production branch (`prod`) that holds what is deployed |
| `After a deploy` | `rebase, else replace`; `rebase, else merge`; `merge` ("After a deploy" below) |
| `Hotfix` | `main`; or the production branch and the current release branch, one pull request to each |
| `Release names` | a version number, a date, or a list of names and the order it is used in |
| `Added policies` | what the team requires above the minimum of `workspace.md` "Protected branches" |

A repository deployed from `main` has no production branch to align and no release names, so only `Work goes into`, `Production from`, `Hotfix` and `Added policies` apply. This is the recommended flow for a new project: `main`, with a tag on every deployed commit.

## Nothing on the production branch is missing

Before a release, and again before the production branch is replaced, check that the production branch holds nothing the release branch lacks: a hotfix that went to production only would be lost.

```bash
git fetch origin
git log --oneline origin/<release branch>..origin/<production branch>
git merge-tree --write-tree origin/<release branch> origin/<production branch>
git rev-parse "origin/<release branch>^{tree}"
```

The log lists candidates only. A hotfix merged to both branches has a different hash on each, and it may have reached one of them as several pull requests, so neither the hashes nor `git cherry` settle it. The trial merge does, and it touches no branch: when its first output line equals the tree of the release branch, nothing is missing. When it differs or reports a conflict, name the commits to the owner and stop; the missing change goes to the release branch first.

## Production tags

A tag on every deployed commit answers what is in production without asking anyone, and it keeps the old tip when the production branch is replaced. The pipeline makes the tag, not a person or the agent: a job after each production stage, so a failed deploy leaves no tag.

- **Name:** `prod/<target>/<yyyy-MM-dd-HHmm>-<last part of the branch>`, in the team's time zone. A project with one production target leaves the target out. The date keeps a version tool from reading the tag as a version; check that the computed version is the same with and without the tag.
- **Annotated, never moved or deleted.** A repeated deploy or a return to an older version gets a new tag, so the newest tag of a target is always what runs there.
- **A failed tag does not fail the deploy.** The run then ends as partially succeeded and leaves no tag, so before trusting the newest tag check that no later production run exists.

## After a deploy

The goal of `rebase, else replace` is that the tip of the production branch is the deployed commit itself, with the same hash. Do it on the day of the deploy: until then a hotfix cut from the production branch starts from old code.

| Way | Deployed hash is in the history | Tip is the deployed commit | When the production branch has commits of its own |
|---|---|---|---|
| Rebase | only without such commits | only without such commits | rewrites the hashes |
| Merge | yes | no, a merge commit is on top | works, possibly with conflicts |
| Replace | yes | yes | works, without conflicts |

Take the deployed commit from the production tag or the pipeline run, not from the release branch, which may have moved on. When the production targets are on different commits, stop and ask the owner.

**Choose.** `git merge-base --is-ancestor origin/<production branch> <deployed commit>` succeeds when the production branch has no commits of its own. Then a pull request completed by rebase can keep the hashes. After it completes, compare the tip with the deployed commit; when they differ, the host rewrote the commits, so replace the branch. When the check fails, use the second way from the profile.

After a merge, cut the next release branch from the production branch, or the merge commit stays a commit of its own and the next rebase is not possible either.

### Replacing the branches

The agent never deletes a branch (`workspace.md` "Branches"), so the steps are split. Show the owner the whole list with the commits before the first write.

1. **Agent:** the check from "Nothing on the production branch is missing".
2. **Agent, after confirmation:** create the next release branch from the tip of the current one, named by `Release names`.
3. **Agent:** check that a production tag holds the tip of the production branch, and name the tag to the owner. The tag is the backup, so no backup branch is made. When no tag holds the tip, stop and ask the owner before the branch is deleted.
4. **Agent, after confirmation:** move every open pull request from the old release branch to the new one, and read back the target.
5. **Person:** when the old release branch is the repository's default branch, make the new one the default. This is a repository setting that the agent's token does not reach, and a default branch cannot be deleted.
6. **Person:** delete the production branch and create it again at once from the deployed commit.
7. **Agent:** verify that the production branch is on the deployed commit, the default branch is the new release branch, no open pull request targets the old one, and the policies cover both new branches.
8. **Person, only after step 7:** delete the old release branch.
9. **Agent:** update the places that name the old release branch as the current one (the profile, topic `AGENTS.md` files), and give the owner a line for the team: new work starts from the new release branch, and a local production branch is reset with `git fetch --prune` and `git checkout -B <production branch> origin/<production branch>`.
