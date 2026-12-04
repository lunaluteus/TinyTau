# TinyTau worker

Read the [Blueprint source rules](../schema/roadmap.md) and [verification guide](../guide/check.md). Work on the first applicable item below unless the user assigns a target.

1. **Fix CI.** If enabled by `gh.fix-ci` in [the configuration](../config.json), inspect the latest failed run on your branch. Use its logs to identify the failing check. Restore synchronized files through the [sync workflow](sync.md) if they drifted, or fix the Lean or rendering failure and repeat the check locally.
2. **Sync a published revision.** Follow [Sync](sync.md) when the configured source has published a newer bundle. Keep the bundle update and formalization changes in separate commits so the impact on the mathematical statement is reviewable.
3. **Repair a formalization.** Revisit existing Lean declarations whose informal statements changed. Repair stale dependencies, links and unused results in the companion modules.
4. **Formalize a ready target.** Pick a statement whose prerequisites already exist. Search the local project and its Lean dependencies before writing new definitions. Attach the matching declaration and proof to the Blueprint according to the [source rules](../schema/roadmap.md).

Check mathematical faithfulness using the [rubrics](../guide/rubrics.md). Run the verification commands for the changed files, then commit one coherent task.

If `gh.auto-push` is true, push to the branch's configured upstream when the latest CI is complete and at least `gh.push-min-interval` minutes have passed since its creation. A fix for a failing run may bypass the interval. Use ordinary fast-forward pushes.
