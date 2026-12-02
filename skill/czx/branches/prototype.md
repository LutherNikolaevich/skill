# prototype

Goal: throwaway code that answers one question. The question decides the shape.

## Pick a shape

- **"Does this logic or state model feel right?"** Build the logic demo below.
- **"What should this look like?"** Build the UI variants below.

Getting this wrong wastes the whole prototype. If the question is ambiguous and the user is away, match the surrounding code (backend module: logic; page or component: UI) and state the assumption at the top of the prototype.

## Rules for both

1. **Throwaway and marked.** Put it near what it prototypes, named so a casual reader sees it is a prototype. Use the project's existing routing and layout convention.
2. **Trivial to run.** One command in the project's task runner, or a single HTML file opened by double-click.
3. **No persistence by default.** State lives in memory. If the question involves a database, use a scratch one named "PROTOTYPE, wipe me".
4. **No polish.** No tests, no error handling beyond what makes it run, no abstractions.
5. **Surface the state.** Show the full relevant state after every action or variant switch.
6. **Capture the answer.** Fold the validated decision into the real code. Commit the prototype to a throwaway branch (never main) and leave a pointer to it on the implementation issue. Record the verdict and the question it settled in the issue or a commit. Main keeps only the decision.

## Logic demo

One self-contained HTML file (plain HTML, CSS, JS, no framework or server) that a non-developer can click through.

1. Write the question and the state model in a visible intro, so a wrong question can be caught.
2. Put the logic in one small pure module inside a `<script>` block: a reducer `(state, action) => state`, an explicit state machine (when legal actions are part of the question), or a set of pure functions. No DOM access inside it. The page calls it, never the reverse, so the validated module can be lifted into the real code.
3. Build the page in domain language, top to bottom: title and one-line question; the current state as a readable labelled panel, re-rendered on each click with what just changed called out; free-play buttons for every action; guided walkthroughs as tabs, each a short scenario description plus real buttons to press in order, starting from a known reset state. Pick awkward scenarios: the happy path, a tricky edge case, an attempt at something that should be illegal.
4. Keep it restrained: clean type, one accent colour, no animation.
5. Hand over the file. The best feedback is "wait, that should not be possible", which is a bug in the idea.

Do not add tests, wire the real database, generalise for later, mix logic with the DOM, or ship the HTML shell. The logic module is the part worth keeping.

## UI variants

Three radically different variants (never more than five) on one route, switched by a `?variant=` search param and a floating bottom bar.

1. Prefer to host them on an existing page, so each variant meets the real header, data, and density. Keep the page's data fetching above the switcher and swap only the rendered subtree. Use a new throwaway route (named with "prototype") only when nothing nearby can host it.
2. Variants differ in structure: layout, information hierarchy, primary affordance. Three card grids with different colours are wallpaper. If two drafts are alike, redo one under "do not use a card grid". Name them `VariantA`, `VariantB`, `VariantC`, using the project's component and styling system.
3. The switcher is one shared component: left and right arrows that wrap, the current key and name (`B (Sidebar layout)`), arrow keys that cycle except while an input, textarea, or `contenteditable` has focus, `router.replace` to keep the URL shareable, a look distinct from the page, and hidden when `NODE_ENV` is `production`.
4. Hand over the URL and the variant keys. Expect "the header from B with the sidebar from C".
5. When one wins, fold it into the real code, rewriting it properly because prototype code skipped tests and error handling. Park the other variants and the switcher on the throwaway branch. Remove them from main.

Variants must not call real mutations. Point any write at a stub.
