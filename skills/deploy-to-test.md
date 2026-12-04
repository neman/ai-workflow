# Deploy to test

A checklist for recording a deploy of a release branch to a test environment: which board items the deploy brings to testing, a dated entry on the release's wiki page, and moving those items to the state that tells QA they can be tested. The owner deploys; the agent records it. The project's values are in the profile's `Deploy to test` field (`AGENTS.md` of the backlog): the wiki folder that holds one page per release, the date format of an entry, and the board state that means "ready for test". The calls are in `../azure-devops.md` ("Reading a pull request", "Wiki"); the rules for board writes are in `../board.md`. Without `Wiki: yes` in the profile, the agent writes the entry into the session and the owner pastes it.

## Steps

1. **Name the deploy.** The release branch and the date come from the owner; the date is today unless they say otherwise. `git fetch` each code repository of the workspace profile and keep the ones that have the branch on the remote.
2. **List the candidates.** In each repository, `git log --first-parent --format="%h %ad %s" --date=short origin/<production branch>..origin/<release branch>`: each merge commit names its PR. Read the board items linked to each PR. Name the production branch you compared against: it is moved by hand and can lag, so a long list of PRs the owner knows are in production means the base is wrong; ask for the right commit then.
3. **Compare with the release page.** Read the release's page in the wiki folder, when it exists. An item already listed in an earlier entry is a candidate again only when a PR linked to it was merged after that entry's date (a fix for something QA found); say which.
4. **Read each item**: type, state, title. Note:
   - an item whose PR also reached production through another PR (a fix merged to both branches): it is checked on production, not on the test environment, so by default it stays off the page and its state is not changed. Name it in the list of step 5 as left out, with the PR that took it to production; the owner can put it back;
   - a Task: the item that goes on the page and changes state is usually its parent; ask when it is not clear;
   - an item already in the ready-for-test state, or past it (in testing, done): it goes on the page, its state is not changed.
5. **Show the list and wait for confirmation**: the page path and whether it is created, the new entry exactly as it will be written, and every state change as `#id: <from> → <to>`. The confirmation covers that list; this is the owner asking for those state changes (`../board.md`).
6. **Write the wiki entry** (`../azure-devops.md` "Wiki"). A new release gets a new page in the folder; a new page lands at the top of the folder, which keeps the newest release first. On an existing page, the new entry goes above the earlier ones, so the newest deploy is first. Follow the format of the previous entries: the date line, a blank line, one `#<id>` per line.
7. **Move the items** to the ready-for-test state in one board write that changes only `System.State`, then read the state back. A state change the process refuses is reported with its error, not retried through another state.
8. **Report**: a link to the page, the items moved and from which state, the items left as they were and why, and the items left out because they are already in production.

The record is the wiki page; nothing is written to the backlog unless a finding comes up (an item whose PR is merged but whose state is far behind, a PR with no linked item), which becomes a ticket as usual.
