---
name: pickup
description: Use when the user asks to pick up the next ticket from a Jira board (e.g. "pickup ZEN"). Selects the next eligible Selected for Development ticket, asks for approval in chat, then runs implement-ticket on it.
argument-hint: <BOARD-KEY>
disable-model-invocation: true
---

# Pick Up Next Ticket

The user gives a board key (e.g. `ZEN`). If missing, ask for it.

Read `/Users/jakeschwartz/zignal-repos/_workspace/boards/<KEY>.md`. If it doesn't exist, stop and tell the user. Use its cloudId, JQL, Component-to-repo table, and board rules below.

## 1. One In Progress per board
Run the board's **In-progress check** JQL with `searchJiraIssuesUsingJql`. If it returns any ticket, stop: report its key and summary and that the board already has one In Progress. Do not offer to resume it.

## 2. Find candidates
Run the board's **Candidate tickets** JQL. Keep the returned rank order. If none, say so and stop.

## 3. Skip tickets with busy repos
A repo is **busy** when, in `/Users/jakeschwartz/zignal-repos/<repo>`:
- the current branch matches `^[A-Z][A-Z0-9]+-[0-9]+$` (another ticket's branch), or
- `git status --porcelain --untracked-files=no` is non-empty.

For each candidate in order, read its Components field (`getJiraIssue`, fields `components`) and map each component to a repo dir with the board's Component table. Skip the ticket if any mapped repo is busy. If the ticket has no component, or a component isn't in the table, its repos are unknown: don't skip it, because `implement-ticket` stops on a dirty tree. Record each skip with its reason. If every candidate is skipped, report the skips and stop.

## 4. Ask for approval in chat
Show the ticket key, summary, Jira link `https://politear.atlassian.net/browse/<KEY>`, repos from the Component field (or "unknown"), and the skipped tickets with reasons. Ask: Start, Skip to next, or Stop? Recommend Start.

- Start: go to step 5.
- Skip to next: take the next eligible ticket from step 3 and repeat this step. If none are left, report that and stop.
- Stop or no clear answer: stop. Claim nothing.

## 5. Implement
Read `~/.claude/skills/implement-ticket/SKILL.md` and follow it inline for the approved ticket key, starting at its step 1. It owns claiming the ticket, the transition to In Progress, branching, implementation, review, and the PR. Don't claim or transition the ticket before this point.
