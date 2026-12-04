# Sync the human Blueprint

Read the upstream repository and ref in [the configuration](../config.json). Resolve the configured branch or tag to a commit and check for its `ast-<commit-sha>` release. If the release is pending, keep the current lock and report that the publication is pending.

Run [the documented sync command](../../docs/pandoc-ast-prototype.md#sync-and-ci). If CI reports that a synchronized file changed without an upstream update, run the same command with the commit already in [the lock](../sync.json).

Review changes to imported statements by label. When the hypotheses or conclusion changed, inspect the corresponding Lean declaration and record any required repair. Keep companion files when a chapter disappears so their formalizations remain available for deliberate reattachment or cleanup.

Run the [checks](../guide/check.md) and commit the synchronized files and lock together.
