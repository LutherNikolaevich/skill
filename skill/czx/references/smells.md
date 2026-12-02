# smells

Loaded by `review.md`. A fixed baseline of Fowler code smells (Refactoring, ch. 3) that applies even when the repo documents no standards.

Two rules bind it:

- **The repo overrides.** A documented repo standard wins. Where it endorses something the baseline flags, drop the smell.
- **Always a judgement call.** Label each as "possible Feature Envy", never as a hard violation. Skip anything a linter or formatter already enforces.

Each reads: what it is, then the fix.

- **Mysterious Name**: a function, variable, or type whose name does not reveal what it does or holds. Rename it. If no honest name comes, the design is murky.
- **Duplicated Code**: the same logic shape in more than one hunk or file. Extract the shared shape and call it from both.
- **Feature Envy**: a method that reaches into another object's data more than its own. Move it onto the data it envies.
- **Data Clumps**: the same few fields or parameters travel together. Bundle them into one type.
- **Primitive Obsession**: a primitive or string standing in for a domain concept. Give the concept its own small type.
- **Repeated Switches**: the same switch or if-cascade on one type recurs. Replace with polymorphism, or one map both sites share.
- **Shotgun Surgery**: one logical change forces scattered edits across many files. Gather what changes together into one module.
- **Divergent Change**: one file or module is edited for several unrelated reasons. Split so each changes for one reason.
- **Speculative Generality**: abstraction, parameters, or hooks for needs the spec does not have. Delete it and inline until a real need shows.
- **Message Chains**: long `a.b().c().d()` navigation the caller should not depend on. Hide the walk behind one method on the first object.
- **Middle Man**: a class or function that mostly delegates onward. Cut it and call the real target.
- **Refused Bequest**: a subclass or implementer that ignores or overrides most of what it inherits. Drop the inheritance and compose.
