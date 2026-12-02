# wayfinding

Loaded by `plan.md` when a loose idea is too big for one session and the way to the goal is not yet visible. Wayfinding finds the way. It does not charge at the destination.

## Shape

- **Destination**: what the end of this effort looks like (a spec to hand off, a decision to lock, a change in place). Name it first, because it fixes scope.
- **Map**: one index document or issue (label `wayfinder:map` on a tracker). It holds the Destination, Notes (domain, skills to consult, preferences), Decisions so far (one line and a link per closed ticket), Not yet specified, and Out of scope. The map points to detail and never restates it.
- **Decision tickets**: each is a question sized to one session, a child of the map. Refer to every ticket by its name, never a bare number.
- **Frontier**: the open, unblocked, unclaimed tickets. Claim a ticket (assign it) before working it.

Without a tracker, keep the map and tickets as files under `.scratch/<slug>/`.

## Ticket types

- **Research** (agent alone): a fact outside the working directory that a decision waits on. Resolved per `research.md`.
- **Prototype** (with the human): a cheap rough artifact to react to, per `prototype.md`.
- **Grilling** (with the human): conversation, the default. Per `clarify.md` and `domain-model.md`. The agent never answers the human's side.
- **Task**: manual work that must happen before a decision can be made (sign up for a service, provision access). It unblocks a decision and delivers nothing toward the destination alone.

## Fog of war

Chart only what you can see. Decisions you can tell are coming but cannot phrase sharply go in Not yet specified, written loosely. The test: ticket it when you can state the question precisely now, even if you cannot answer it. Resolving a ticket clears fog and graduates whatever is now specifiable into new tickets.

Work beyond the destination is out of scope. Close any such ticket and leave one line with the reason. It never goes in Decisions so far.

## Modes

Chart the map (one session): name the destination with `clarify.md`, then grill breadth-first for the open decisions and the first takeable steps. If no fog appears and one session can hold the journey, skip the map and ask the user how to proceed. Create the map, create the tickets you can specify (ids first, blocking edges in a second pass), sketch the rest as fog, start research tickets in parallel, then stop.

Work the map (one ticket per session, except research): load the map only, take the named ticket or the first on the frontier, claim it, resolve it as its type, post the answer as a resolution comment, close it, add a one-line pointer to Decisions so far, then add new tickets, graduate fog, and rule out anything beyond the destination. Other sessions may edit the tracker at the same time.

Planning is the default. Each ticket resolves a decision, and the map is done when nothing is left to decide. The urge to just do the work usually means the edge of the map is reached.
