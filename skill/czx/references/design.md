# design

Loaded by `architect.md`, and by `testing.md` when the shape of an interface is in question. Use these terms exactly. Do not substitute component, service, API, or boundary.

## Vocabulary

- **Module**: anything with an interface and an implementation, at any scale: a function, class, package, or slice.
- **Interface**: everything a caller must know to use the module correctly: types, invariants, ordering, error modes, required configuration, performance traits.
- **Implementation**: what is inside the module.
- **Depth**: leverage at the interface, the behavior a caller can exercise per unit of interface learned. Deep: lots of behavior behind a small interface. Shallow: the interface is nearly as complex as the implementation.
- **Seam**: a place where behavior can change without editing in that place; the location where a module's interface lives.
- **Adapter**: a concrete thing that satisfies an interface at a seam. It names a role, not contents.
- **Leverage**: what callers gain from depth. One implementation pays back across many call sites and tests.
- **Locality**: what maintainers gain from depth. Change, bugs, and knowledge concentrate in one place.

## Principles

- Depth belongs to the interface, not the implementation. A deep module may be built from small parts that stay out of its interface.
- **Deletion test.** Imagine deleting the module. If the complexity vanishes, it was a pass-through. If it reappears across N callers, the module earned its place.
- **The interface is the test surface.** Callers and tests cross the same seam. Wanting to test past the interface means the module has the wrong shape.
- **One adapter is a hypothetical seam. Two adapters is a real one.** Add a seam only where something varies across it.

## Design for testability

1. Accept dependencies instead of creating them.
2. Return results instead of mutating in place.
3. Keep the surface small: fewer methods, fewer parameters, fewer tests.

## Deepening a cluster of shallow modules

Classify each dependency first. The category sets how the deepened module is tested.

1. **In-process**: pure computation, in-memory state. Merge the modules and test through the new interface. No adapter.
2. **Local-substitutable**: has a local stand-in (an in-memory database, a temp file system). Test with the stand-in. The seam stays internal.
3. **Remote but owned**: your own service across a network. Define a port at the seam, with a production adapter (HTTP, queue) and an in-memory adapter for tests.
4. **True external**: a third-party service. Inject it as a port. Tests supply a mock adapter.

Testing: replace, do not layer. Once tests exist at the deepened interface, delete the old unit tests on the shallow modules. Assert on observable outcomes. A test that must change when the implementation changes is testing past the interface.

## Design it twice

Use when the user wants alternatives for a chosen candidate. The first idea is rarely the best.

1. Frame the problem space for the user: constraints, dependencies and their category, and a rough sketch that makes the constraints concrete. Show it, then go straight to step 2.
2. Produce three or more radically different interfaces, each under a different constraint: (a) minimize to one to three entry points; (b) maximize flexibility; (c) make the most common caller's default case trivial; (d) ports and adapters for cross-seam dependencies. Run them as parallel subagents with fresh context when available, otherwise one after another. Give each the project's glossary vocabulary.
3. Each design returns: the interface (including invariants and error modes), a usage example, what hides behind the seam, the dependency strategy, and trade-offs.
4. Present them one at a time, compare on depth, locality, and seam placement, then recommend one or a hybrid. Give a strong read, not a menu.
