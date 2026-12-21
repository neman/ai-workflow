# Time report

A checklist for reporting the hours spent on a piece of work, finished or in part: per person and per deliverable, with the evidence behind each number, and a specification of hours that goes to the client with an invoice. The record lives in `estimates/<topic>/` of the backlog (`../backlog.md` "Estimates"). The working day and where each person's hours are recorded come from the profile's `Time records` field, and the language from its `Language` (`AGENTS.md` of the backlog). Board reads follow `../azure-devops.md` "MCP or REST" (or `../github.md`).

## Steps

1. **Fix the scope and the period.** Name the top board item (a Feature or an Epic) or the list of items, the period, and the estimate or proposal the work was agreed on, with its scope and out-of-scope list: an estimate made by `estimate.md`, or the proposal the client received. Read every descendant of the top item, any state, recursively, and the items carrying the work's tag; an item outside the tree that belongs to the work is named and the owner confirms it. For support, the items are the cases of the support log in the status asked for (resolved, by default) within the period; the cases left out (in progress, waiting, rows without a status) are named with whatever hours they carry.
2. **Take the recorded hours.** For each person with a time record, sum their hours per item of step 1. List the rows of the period whose item is outside the list but whose text names the work, and ask about each. A log that records hours per item, already summed over everyone (a support log), is taken per item instead; an item with an empty cell takes the hours from a personal record that names it, and the record says so. Recorded hours are facts: copy them as they stand.
3. **Reconstruct the hours of a person without a record.** Collect, day by day, the traces of their work on these items:
   - commits in the code repositories and in the backlog (the plan or change of the work, the reviews of its pull requests);
   - pull requests they created, and those they reviewed with the number of iterations;
   - board edits, by `System.ChangedDate` (`revisedDate` is when a revision was superseded, not when it was made);
   - sent mail and meetings on the subject, when the owner can name them.

   A day's span from the first trace to the last is an upper bound: other work fills the same day, and agent commits and board edits come in bursts that show when, not how long. Group the days by phase (analysis and proposal, architecture, code review and running the work, the person's own deliverables, release), and give each phase a range and its middle. Name a phase that left few traces, such as planning done on a branch that is gone or in a document sent by mail.
4. **Check the sums**: each person's total equals the sum of their rows, and no day is counted twice, once from a record and again from traces.
5. **Mark the work beyond the agreed scope**: every item that was done and that the estimate or proposal excluded or did not contain, with its hours (the recorded hours, plus the share of review and examples that belongs to it). Whether it is billed is the owner's decision; the documents show it as its own line and say nothing about the price.
6. **Mark what is left**: the items of the work not done yet, and the steps still ahead (release, joint testing, acceptance). Name them without hours unless the owner asks for an estimate of them (`estimate.md`).
7. **Show the owner and wait**: per person the recorded hours and the reconstructed range with its middle, the work beyond the scope, and what is left. The owner picks each reconstructed number, the middle by default; that confirmation is what the client document may use.
8. **Write the record** in `estimates/<topic>/<yyyy-mm-dd>-<name>.md`, the name in the profile's language: the status, the sources (time record files, board query, repositories, period), the table per item and person, the reconstruction with its days and traces, the work beyond the scope, what is left, and the confirmed numbers.
9. **Write the client document** in its own file in the same folder, or in the format the owner names (then link it from the record, and when the owner exports it, as Word or PDF, the exported file goes into the folder too):
   - the header: client, contractor, subject, the proposal it rests on with its date, the period, the state of the work;
   - a summary: total hours and person-days (hours divided by the working day), the part within the agreed scope, and the comparison with the estimate;
   - a table per deliverable in the client's terms, following the proposal's own list, with a column of hours per role (roles, not names, unless the owner asks) and a total row;
   - the work beyond the scope as its own table;
   - the billing table: hours, rate, amount; the rate comes from the owner, and its cells stay empty until then;
   - what the document does not cover (step 6).

   No board ids, pull requests or internal ranges; only the confirmed numbers.
10. **Calibrate.** When the work had an estimate, add a row to `estimates/calibration.md` (`../backlog.md` "Estimates"): the estimate and its unit, whether the work was done with agents, the actual hours within the agreed scope, and the ratio.
11. **Report to the owner**: the totals, the line beyond the scope, what is left, the empty cells of the client document, and a short answer ready for whoever asked for the number: the total in hours and person-days, then the hours by kind of work (development, analysis, review, support by outcome type), without the names of the people. Support with change requests is split, since a change request may be billed as development.

The client document is a draft until the owner sends it. When the owner says it was sent, record the date and the recipient in the record and set its status to `completed`.
