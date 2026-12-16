# Deploy to production

A checklist for one production release, from the branch check to the aligned branches and the client message. The agent prepares, starts the runs, watches and verifies; a person approves every deploy and checks every target. The branch rules are in `../delivery.md`, the calls in the code host's file (`../azure-devops.md` "Pipelines"). The project's values are in the backlog profile (`AGENTS.md`), field `Deploy to production`: the pipeline of each repository, its production stages in the order they are deployed, who approves, and what is looked at on each target. When the field is missing, read the pipeline YAML, ask the owner for the rest and offer to add the field.

A hotfix follows the same steps from the branch that `Hotfix` in the release flow names.

## Steps

1. **Pin the commits.** `git fetch --tags` in every repository of the workspace profile. For each, name the commit in production (`release-notes.md` step 1) and the tip of the branch being released. A repository where they are equal is left out, by name. Done when every repository has both commits or a reason for being left out.
2. **Check that nothing in production is missing** from the release branch: `../delivery.md` "Nothing on the production branch is missing". A repository deployed from `main` has no production branch, so compare with the commit in production instead.
3. **Compare with the test environment.** Name the commit that was last deployed there and every PR merged after it. Those PRs go to production without having been on the test environment; the owner decides whether they are deployed there first.
4. **List what the deploy needs**: `release-notes.md` step 4 (migrations, configuration, order between repositories). Open the release record now (`release-notes.md` step 5), so the next steps are written down as they happen.
5. **Show the runs and wait for confirmation**: for each repository the pipeline, the branch, the pinned commit, the stages that will deploy and the stages that will be skipped. The confirmation covers that list. Repeat steps 1 and 2 first when time has passed since they ran.
6. **Start the runs**, with only the production stages and the pinned commit, then read back from each run its `sourceVersion` and its stages. A skipped stage can show as pending until the build finishes; check again before the first approval that every stage outside the list is skipped. Give the owner a link to each run.
7. **Deploy one target at a time**, in the order from the profile:
   - the owner approves the repository that goes first (step 4, usually the backend), and the next one only when the first has finished on that target;
   - the agent watches the stage and reports its result, with the failed step and the end of its log when it fails;
   - the owner checks the target and says so before the next target is approved.

   The check on production is looking only: sign in, open the lists and the details of an existing record, see that the new parts of the screen are there. Nothing is created, saved or issued, so offer only checks that need no write. When a stage or a check fails, stop before the next target and let the owner choose between a fix and returning that target to the previous commit.
8. **Verify the production tags**: one per repository and target, on the pinned commit (`../delivery.md` "Production tags"). Without tags from the pipeline, write the commit, run and time of each target into the record.
9. **Align the branches**: `../delivery.md` "After a deploy", on the same day.
10. **Write the client message and finish the record**: `release-notes.md` steps 3 to 7. Look in the open support cases and their sent replies for a promise tied to this release ("we will let you know", "do not use this until the next version") and answer each one in the message.

Done when every target is verified by the owner, the tip of the production branch is what the release flow asks for, and the record is `completed`.
