---
name: implement-ticket
description: Use when the user asks to implement, work on, start, or pick up a Jira ticket by key (e.g. ZEN-3049, ACH-545), or pastes a ticket description to build.
argument-hint: <TICKET-KEY>
disable-model-invocation: true
---

# Implement Jira Ticket

The user gives a ticket key (e.g. `ZEN-3049`). If they only paste a description, ask for the key.

## 1. Fetch the ticket
`getJiraIssue` with cloudId `politear.atlassian.net`, `responseContentFormat: "markdown"`. Read the summary, description, and tech notes.

## 2. Claim it in Jira
- `atlassianUserInfo` for Jake's accountId.
- `editJiraIssue`: set `assignee` and the **Developer** field (`customfield_13300`) to `{"accountId": "<Jake's accountId>"}`. Leave Reviewer (`customfield_13301`) alone.
- `getTransitionsForJiraIssue`, then `transitionJiraIssue` using the id of the transition named **In Progress**. If none is offered, stop and tell the user which transitions are available.

## 3. Branch
- Work in the repo the ticket affects. No git worktrees.
- Branch off the repo's real local working branch (e.g. `develop` for zcat-jobs, not `main`).
- Branch name is the bare ticket key (`ZEN-3049`): no prefix, no description. This overrides repo CLAUDE.md conventions.
- Cut the branch before the first commit.

## 4. Implement
1. Read megamemory first: `understand` with the ticket summary and affected area. Use what it returns to narrow the search.
2. Find affected files by searching (max 10 files). Spend no more than 2 minutes exploring.
3. Clarify before writing code: if the ticket is ambiguous, has missing facts, or admits more than one reasonable approach, ask the user in chat. Write no code until it's answered. If nothing is unclear, continue.
4. Implement the change.
5. Run existing tests to verify.
6. Remove unused variables, dead imports, and leftovers created by the change.

## 5. Ponytail review
Run the `ponytail:ponytail-review` skill on the uncommitted diff (`git add -N` new files first). Fix each valid finding, and note any you reject with a one-line reason. If anything changed, re-run the tests and redo the cleanup from step 4.6. Don't ask in chat.

## 6. Commit, push, PR
The council review reads the PR on GitHub, so the PR comes first.

- Commit with message `<KEY>: <ticket summary>`, ending with the attribution lines from the session's system-reminder if one is present.
- `git push -u origin <KEY>`.
- `gh pr create` against the branch you cut from, title `<KEY>: <ticket summary>`, body with a short summary and the Jira link `https://politear.atlassian.net/browse/<KEY>`.

## 7. Council review
1. Run the `council-review` skill on each PR, with the ticket text from step 1 as `--ticket`. Run it in the background. Do not post the review to the PR unless the user asks.
2. Fix each valid finding. Note any you reject with a one-line reason.
3. If anything changed, re-run the tests, redo the cleanup from step 4.6, commit, push, and review that PR again.
4. A round with no valid findings counts as approval: go to step 8.

## 8. Wrap up
- Update megamemory with relevant findings: `record` new or changed concepts, with file paths, parameter names and defaults, and the rationale. Link them to existing concepts.
- Show the PR URL and a summary of all files changed.
