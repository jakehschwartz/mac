---
name: comment-audit
description: Audit every code comment in a codebase. Delete tautologies and stale comments, ticket the hacks behind excuse comments, move decision records into ADRs, then add a ratcheting lint rule. Use when the user asks to audit, clean up or ban code comments.
---

Take a look at every code comment in the codebase.

Categorize each comment as:
- Tautology: simply repeats what is already visible from the code
- Excuse: many comments allow the agent to get away with a hacky implementation, which then gets propagated through the code
- Stale: references code or implementation information that is no longer relevant
- Decision Record: documents an important, non-obvious decision about the code

For each comment, take this action:
- Tautology/Stale: delete the comment
- Excuse: delete the comment and file a ticket to fix the hacky implementation
- Decision Record: move it into an ADR

Once this is done:
- Create a lint rule banning un-allowed comments for the codebase
- Take a ratchet approach, assuming not all comments will be deleted this PR
- Create a /delete-comment skill in this repository so we can repeat this process later
- Estimate for me how many lines of code we'll shed by deleting all comments

Comments that can be kept:
- Method/function summaries
- The "why" behind any business logic
- A one-line pointer to any workaround or decision doc
