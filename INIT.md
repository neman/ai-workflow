# INIT: set up or check a workspace

Instructions for an agent (Claude Code or Codex) asked to set up a workspace folder for this module, or to check one that already uses it. The workspace is the folder that holds a project's code repositories side by side; it is usually not a git repository itself. Module address: `https://github.com/neman/ai-workflow`.

Idempotent: every step first checks whether its result already exists and then skips it, so running this on a finished workspace changes nothing. Never commit, push, or create remote repositories; those stay with the person.

Run every step in order. Ask questions through the interactive choice tool, recommended option first; it takes at most four questions per call, so a larger round is two consecutive calls.

## Step 1: Survey

Collect, from the workspace folder:

- code repositories: every direct subfolder that contains `.git`;
- the workspace `AGENTS.md`: exists or missing;
- the backlog: a subfolder that contains `.ai-workflow/` (if several, stop and ask which); if none, note the candidate name `ai-backlog`;
- inside the backlog, if found: `.ai-workflow/backlog.md` present and non-empty (an empty `.ai-workflow/` means the submodule is not initialised), `AGENTS.md`, `docs/agents/decisions.md`, the folders from `backlog.md` "Folders";
- each code repository's `AGENTS.md`: missing; starting with the pointer paragraph from Step 5; starting with only its first sentence, `Read ../AGENTS.md before starting.` (partial); or without either;
- each code repository's `.claude/settings.json`: turns attribution off as in `.ai-workflow/workspace.md` "Agent attribution is off in every repository"; exists without those keys (partial); or missing;
- OpenSpec: `openspec --version` installed or not; in the backlog, `.openspec-store/store.yaml` and `openspec/`, and whether that store is registered on this machine (`openspec store list` names its id; registration is per machine, so a cloned backlog carries `store.yaml` but is not registered until Step 3); in each code repository, `openspec/` (a `config.yaml` with a `store:` line is the expected shape; `openspec/specs/` or `openspec/changes/` inside a code repository is planning in the wrong place, to report under Step 5);
- loose Markdown files in the workspace folder (for example `*findings*.md`, `*notes*.md`): candidates for the backlog;
- remote branches of each repository (`git -C <repo> branch -r`), to propose shared branches and to check the names against `.ai-workflow/workspace.md` "Branches";
- for the release flow (`.ai-workflow/delivery.md` "Release flow"): the default branch of each repository (`git -C <repo> ls-remote --symref origin HEAD`), whether it has release and production branches, its latest tags, and, when the token already works, the branch policies and the branch of the last production pipeline run;
- the remote address of each repository (`git -C <repo> remote get-url origin`), to tell the code host: `dev.azure.com` or `visualstudio.com` is Azure DevOps, `github.com` is GitHub.

Print the survey as a table `Item | Status (exists / missing / partial)`. Everything marked `exists` is skipped below.

## Step 2: Questions

Ask only what the survey did not answer. On a workspace that already has both profiles, every answer comes from them and only a field or section they lack is asked. Defaults in parentheses are the recommended option.

1. Backlog folder name (`ai-backlog`, or the existing one).
2. Who works here: names of the people who run agent sessions.
3. Language of backlog items and board text (English).
4. Shared branches: `main`, `dev`, `release/*` (the default from `workspace.md` "Branches"), adjusted from the surveyed remote branches.
5. Branch naming deviations: list the surveyed remote branches that do not match the convention in `workspace.md` "Branches", and ask whether each is a legacy branch to record under `## Conventions` or a stale branch to ignore. The convention itself is not asked; it is the same in every project.
6. Tracker: one that has a file in the module (Azure DevOps or GitHub), or none. If GitHub: the repository whose issues are the board, as `<owner>/<repo>`; with one code repository in the workspace it is that one and is not asked. If Azure DevOps: organization, project, server name (`azure-devops` for the first organization on this machine, `azure-devops-<org>` for further ones), environment variable name (`PERSONAL_ACCESS_TOKEN` for the first, `ADO_PAT_<ORG>` for further ones), and whether the agent registers, configures and runs pipelines (`yes` / `no`; `yes` adds four scopes to the PAT, `azure-devops.md` "Setup", step 1), and whether the agent reads and edits the project wiki (`yes` / `no`; `yes` adds the Wiki scope to the PAT, same step). When the team records deploys to a test environment on the wiki: the folder of release pages, the date format of an entry and the board state that means ready for test (`Deploy to test`, `skills/deploy-to-test.md`); otherwise `none`. With any tracker: whether QA tests from the board (`yes` / `no` / `TBD`), and which state changes the agent makes on its own (`States set by the agent`: `none` by default, `board.md` "Entering items"). The code host is not asked: it comes from the surveyed remote addresses, and is `none` when they name a host that has no file in the module (pull requests then stay with the person; say so in the report). Its fields are asked only when it differs from the tracker.
7. For each loose Markdown file from the survey: move it into the backlog as ticket(s), or leave it.
8. Backlog commits: `owner` (the default; the agent commits the backlog only when asked), `agent, for closing reviews` (the agent commits and pushes the backlog itself after closing a code review) or `agent, for reviews` (also after the owner reports approving a reviewed pull request); `backlog.md` "Git".
9. Spec-driven changes: `none` (the default; plans live in `plans/`) or `OpenSpec store <id>` (the backlog is an OpenSpec store and a piece of work may be planned as an OpenSpec change instead of a plan, chosen per piece of work, `openspec.md`). Asked only when `openspec --version` works or the survey found `openspec/` somewhere; the id is a kebab-case name, the backlog folder name by default.
10. Browser testing: `none` (the default) or the test environment addresses an agent may open, the account it uses and any actions left out (`skills/browser-testing.md`); `TBD` when the project will test through a browser but the values are not known yet.
11. Release flow (`delivery.md` "Release flow"): one question per field, each with the options from its table, and the one the survey points to first. `Work goes into` is `main`, `dev` or the current `release/*`; recommend the branch that recent pull requests target. `Production from` is asked first of the rest, per group of repositories that release the same way; with nothing to go by, recommend `main` with a tag on every deployed commit. `After a deploy` and `Release names` are asked only for repositories with a production branch; recommend `rebase, else replace`. `Added policies` lists the policies the survey found above the minimum, for the person to confirm. `TBD` when the project has not been released yet. When a production pipeline exists, also fill the backlog profile's `Deploy to production` (`skills/deploy-to-production.md`): pipelines and stages from the YAML, and ask for the order of the targets, who approves and what is looked at on each target.
12. Time records (`skills/estimate.md`, `skills/time-report.md`): the working day in hours (8), and for each person from item 2 where their hours are recorded (a timesheet file and its columns, a board field) or `none`; `TBD` for a person who does not know yet.

## Step 3: Backlog

Skip each item that exists.

```powershell
New-Item -ItemType Directory <backlog>
git -C <backlog> init
git -C <backlog> submodule add https://github.com/neman/ai-workflow .ai-workflow
```

If `.ai-workflow/` exists but is empty: `git -C <backlog> submodule update --init`.

Then, inside `<backlog>`:

- the folders from `.ai-workflow/backlog.md` "Folders", each with an empty `.gitkeep`: `plans/active`, `plans/proposed`, `plans/completed`, `tickets/active`, `tickets/completed`, `testing-findings`, `code-reviews`, `support/active`, `support/resolved`, `support/triage`, `releases`, `estimates`, `architecture/adr`, `archive`;
- `docs/agents/decisions.md` with the single heading `# Decisions and rule history` and one sentence: dated events that led to a rule, newest first;
- `AGENTS.md` from `.ai-workflow/templates/backlog-AGENTS.md`, every `<…>` filled from Step 2 (`TBD` allowed). When the language is English, the Field map body is the sentence "Labels are the canonical English names."; otherwise one row per concept from `backlog.md` "Concepts the field map covers", asked from the person in one round;
- `README.md` with two sentences: what the folder is, and `git clone --recurse-submodules` (or `git submodule update --init` after a plain clone), plus a pointer to `.ai-workflow/README.md`;
- `.gitignore` only if the person names files to exclude;
- with `OpenSpec store <id>`: `openspec store register <backlog> --id <id> --yes` whenever the survey found the store not registered on this machine (it creates `.openspec-store/store.yaml` when missing, and only registers an existing one otherwise), `openspec/config.yaml` with `context` naming the profile's language, and the skill files from `openspec init --tools <tools>` run in the backlog root. Then `openspec doctor` is healthy.

Claude Code reads `AGENTS.md` directly. If, in Step 8, a fresh session does not report the file as loaded, add `CLAUDE.md` containing the single line `@AGENTS.md`.

## Step 4: Workspace `AGENTS.md`

The workspace folder is not under version control, so the backlog keeps a copy of this file at `<backlog>/docs/agents/workspace-AGENTS.md`; that copy is how a second person or machine gets the same profile.

Missing: when the copy exists, create the workspace `AGENTS.md` from it. Otherwise create it from `.ai-workflow/templates/workspace-AGENTS.md` with `<backlog>` replaced by the backlog folder name and the Profile filled from Step 2; fill `## Release flow`; put the branch naming deviations from Step 2 under `## Conventions`, or delete that section when there are none.

Existing: do not overwrite it. Compare it with the template, list what the template has and the file lacks (the pointer line, missing Profile fields, the `## Release flow` section), propose the addition and apply it only after the person confirms.

In both cases, end with the copy identical to the workspace file: create or refresh `<backlog>/docs/agents/workspace-AGENTS.md`.

## Step 5: Code repositories

Every code repository's `AGENTS.md` starts with the pointer paragraph, with `<backlog>` replaced by the backlog folder name:

```text
Read ../AGENTS.md before starting. If it is missing, tell the person once and carry on with this file alone: they set up the workspace by cloning the `<backlog>` repository next to this one and following its `.ai-workflow/INIT.md`, or by copying its `docs/agents/workspace-AGENTS.md` to `../AGENTS.md`.
```

The second sentence is for a checkout whose workspace folder has no profile: a teammate who has not set up the workspace yet, or someone who works in the repository without the backlog. Without it the pointer leads nowhere and the agent drops the workspace rules without a word.

Show the list of repositories whose `AGENTS.md` does not start with the paragraph, and wait for confirmation: these files are under version control and the whole team sees them.

After confirmation, for each listed repository: when the first line is only `Read ../AGENTS.md before starting.` (the earlier form), replace that line with the paragraph; otherwise insert the paragraph followed by a blank line at the top of `AGENTS.md`, or create `AGENTS.md` with only the paragraph when the file is missing. Report which branch each repository is on.

The same confirmation list names each repository whose `.claude/settings.json` is missing or does not turn attribution off (`workspace.md` "Agent attribution is off in every repository"). After confirmation, create the file with the content given there, or add its keys to the existing file without touching the rest.

With `OpenSpec store <id>`, the same confirmation list names each repository that lacks the pointer or holds planning files: after confirmation write `openspec/config.yaml` with the single line `store: <id>` and run `openspec init --tools <tools>` from the repository root (`openspec.md` "Setup"). A repository that holds `openspec/specs/` or `openspec/changes/` is not changed by this step: report it, and the person moves those into the backlog store (`openspec.md` "Where the files live").

## Step 6: Existing findings

For each loose file the person chose to move in Step 2: read it, write one ticket per distinct problem in `<backlog>/tickets/active/` following `backlog.md` (language and labels from the profile; `Source`: manual finding, naming the file and its date), move the original to `<backlog>/archive/`, and list the tickets created.

## Step 7: Tracker and code host

Only when the profile names a tracker or a code host other than `none`. Each has its own file in the module; do the part below for each one named.

**Azure DevOps**, as tracker, code host or both; item 2 only as tracker:

1. `claude mcp get <server-name>`. When it is not registered: walk the person through `.ai-workflow/azure-devops.md` "Setup", with the values from Step 2 substituted into every command. Say explicitly when the terminal must be restarted and that the rest of this step continues in a new session. When Codex is installed (`codex --version`), also check that `~/.codex/config.toml` has the server with `env_vars` as in "Setup"; add it when missing. When the profile says `Pipelines: yes`, the PAT carries the pipeline scopes too: `GET https://dev.azure.com/<organization>/<project>/_apis/pipelines?$top=1&api-version=7.1` with the token answers `200`. When the profile says `Wiki: yes`, the PAT carries the Wiki scope: `GET https://dev.azure.com/<organization>/<project>/_apis/wiki/wikis?api-version=7.1` answers `200` (a token with Wiki `Read` only passes this check too, so ask the person to confirm `Read & Write` on the token page). Any other answer to either check means the token lacks those scopes; walk the person through a new PAT with every scope from "Setup", step 1, and step 2 again. A REST call sees the new token at once, so no restart is needed for that alone.
2. When the server answers (list projects through it, or `Invoke-WebRequest` from the Setup check returns `200`), and only while `Work item types` or `Acceptance criteria field` in the backlog profile's `Board` section is `TBD` or missing: read the project's process template and work item types (`GET https://dev.azure.com/<organization>/_apis/work/processes?api-version=7.1` and the process's work item types, or the server's project tools), find the acceptance criteria field, and fill both. Put the exact registration command used, with values, under `## Project notes` when it is not there yet.

**GitHub**, as tracker, code host or both; item 2 only as tracker:

1. `gh auth status`, then `gh repo view <owner>/<repo> --json visibility,hasIssuesEnabled` for the tracker's repository and for each code repository. When either fails, walk the person through `.ai-workflow/github.md` "Setup"; signing in and switching accounts are theirs.
2. While `Visibility` or `Work item types` in the backlog profile's `Board` section is `TBD` or missing: fill `Visibility` from the call above and read the repository's issue types (`github.md` "Entering items"). `Work item types` is decided with the owner before the first board write and may stay `TBD` until then.

## Step 8: Verify

All of the following must hold; fix what does not and re-check:

- `<backlog>/.ai-workflow/backlog.md` exists and is not empty;
- every relative link and path in the workspace `AGENTS.md` and the backlog `AGENTS.md` resolves to an existing file or folder;
- no `<…>` placeholder is left in either `AGENTS.md` (`TBD` is allowed);
- `<backlog>/docs/agents/workspace-AGENTS.md` is identical to the workspace `AGENTS.md`;
- every code repository's `AGENTS.md` starts with the pointer paragraph from Step 5 (unless the person declined in Step 5; say so in the report);
- every code repository's `.claude/settings.json` is valid JSON and turns attribution off (unless the person declined in Step 5; say so in the report);
- the status listing from `backlog.md` "Item status" runs without error in `<backlog>`;
- with `OpenSpec store <id>`: `openspec doctor` in `<backlog>` and in each code repository reports a healthy store, and `openspec list --store <id>` runs;
- a fresh agent session in `<backlog>`, asked "Where does a new ticket go, which fields must it have, and what do you do before writing to the board?", answers from `backlog.md` and the profile. In a fresh session in one code repository, "You found a bug outside your task: where do you write it and do you commit?" is answered with the backlog path and "the owner commits".

## Step 9: Report

Three lists:

- **Created or changed**: every file, by path.
- **Skipped, already present**: every survey item that was `exists`.
- **For the person**: commit the backlog (`git -C <backlog> add -A` then commit) and the code repositories' `AGENTS.md` and `.claude/settings.json` on a branch of their choosing, merged into every long-lived branch (`main`, `dev`, `release/*`) so that no checkout is without the pointer or the setting; create the backlog's remote repository and add it (`git remote add origin …`); create the PAT and restart the terminal, if Step 7 asked for it; run the two Step 8 questions themselves once.
