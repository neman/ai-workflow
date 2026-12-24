# AGENTS.md

If `.ai-workflow/` is empty, run `git submodule update --init` first. Before creating, moving or changing any item in this folder, read `.ai-workflow/backlog.md`. Before reading or writing the board, a pull request, a pipeline or a wiki page, read `.ai-workflow/board.md` and the file of the tracker or code host (`.ai-workflow/azure-devops.md` for Azure DevOps, `.ai-workflow/github.md` for GitHub). Before creating or changing an OpenSpec change, read `.ai-workflow/openspec.md`.

## Profile

<!-- Fill every field; `TBD` is allowed where the answer is not known yet. -->

- Who works here: <names>
- Language: <language of items and board text>
- Board:
  - Tracker: <Azure DevOps | GitHub | none>
  <!-- The next six lines are the Azure DevOps fields (`.ai-workflow/azure-devops.md` "Setup"); for GitHub they are `Repository: <owner>/<repo>` and `Visibility: <public | private>` (`.ai-workflow/github.md` "Setup"). -->
  - Organization: <organization>
  - Project: <project>
  - MCP server: <server name registered with `claude mcp add`>, token in `<env-var>`
  - Pipelines: <yes | no> (the agent registers, configures and runs pipelines; `yes` needs the pipeline scopes on the PAT)
  - Wiki: <yes | no> (the agent reads and edits the project wiki; `yes` needs the Wiki scope on the PAT)
  - Deploy to test: <wiki folder with one page per release, date format of an entry, board state that means ready for test | none> (`.ai-workflow/skills/deploy-to-test.md`)
  - Deploy to production: <pipeline id of each repository, its production stages in deploy order, who approves, what is looked at on each target | none> (`.ai-workflow/skills/deploy-to-production.md`)
  - Work item types: <e.g. Epic → Feature → PBI → Task>
  - Acceptance criteria field: <e.g. `Microsoft.VSTS.Common.AcceptanceCriteria` | none>
  - QA tests from the board: <yes | no>
  - States set by the agent: <none | the state changes the agent makes on its own, per work item type and event>
- Code host: <Azure DevOps | GitHub | none; with its own fields beneath when it is not the tracker>
- Domain docs: <`CONTEXT.md` and `architecture/adr/`; language rules of the glossary when the language is not English>
- Decisions: `docs/agents/decisions.md`
- Backlog commits: <owner | agent, for closing reviews | agent, for reviews>
- Spec-driven changes: <OpenSpec store `<id>` | none>
- Time records: <working day in hours; per person, where their hours are recorded (a timesheet file and its columns, a board field) or none> (`.ai-workflow/skills/estimate.md`, `.ai-workflow/skills/time-report.md`)
- Browser testing: <allowed environment addresses, account, actions left out, secrets file and key for headless runs | pointer to the project doc with them | none>

## Field map

<!-- When Language is English, replace this section's body with: "Labels are the canonical English names." Otherwise one row per concept listed in `.ai-workflow/backlog.md`, "Concepts the field map covers", e.g. `| Source | Izvor |`. -->

| Concept | Label |
|---|---|

## Agent skills

- Issue tracker: `.ai-workflow/skills/issue-tracker.md`
- Triage labels: `.ai-workflow/skills/triage-labels.md`
- Domain docs: `.ai-workflow/skills/domain.md`
- Closing a review: `.ai-workflow/skills/close-review.md`
- Release notes: `.ai-workflow/skills/release-notes.md`
- Browser testing: `.ai-workflow/skills/browser-testing.md`
- Deploy to test: `.ai-workflow/skills/deploy-to-test.md`
- Deploy to production: `.ai-workflow/skills/deploy-to-production.md`
- Estimate: `.ai-workflow/skills/estimate.md`
- Time report: `.ai-workflow/skills/time-report.md`

## Project notes

<!-- Project-specific rules that are not decisions history: the exact MCP registration command with values, environment quirks, anything `.ai-workflow/` cannot know. Keep it short; dated history goes to `docs/agents/decisions.md`. -->
