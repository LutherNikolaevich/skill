# orchestrate

Loaded by `build.md` when the work is a set of tickets or a spec with blocking edges. Use subagents when the harness has them. Inside herdr (`branches/herdr.md`), an implementer can be any harness in its own worktree. Without subagents, work the frontier yourself, one ticket at a time, using steps 1, 3, 5, and 6 below.

## One ticket

1. Fetch the ticket and state its title before starting. Ask if the reference is ambiguous.
2. Build it test-first at the agreed seams (`testing.md`).
3. Typecheck and run single test files often, the full suite once at the end.
4. Commit to the current branch.
5. Review it (`review.md`) and commit fixes on top.

## Many tickets

The tickets are a task graph, not a list of steps. There is always a frontier of ready tickets.

1. Read the spec and tickets and build the graph.
2. Optionally run one exploration subagent first for the files and docs the tickets need. It saves Markdown notes outside the repo so later subagents skip the exploration.
3. Create one integration branch. When the tracker closes work through pull requests, or the user asks, open a draft PR after the first merge (a branch with no commits ahead cannot open one), marked as closing the spec and tickets.
4. For each frontier ticket, start a fresh implementer subagent in its own worktree and branch. Each one confirms its worktree is based on the integration branch (resetting onto it if not), builds the ticket test-first, and merges the integration tip into its branch before reporting done. Run implementers in the background for concurrency.
5. When an implementer finishes, merge its work into the integration branch with a merger subagent. If that opens new tickets, start more implementers.
6. When every ticket is done, run `review.md` on the integration branch. Fix everything it raises in one fresh implementer.
7. Mark the draft PR ready, or close each ticket the way the tracker closes work, and report the integration branch.
8. Remove every implementer worktree.

## Communication

Start every subagent with a fresh context window. Keep messages sparse and pass context pointers (the spec, tickets, research notes, commits) instead of copies of them.
