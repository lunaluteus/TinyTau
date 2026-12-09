---
name: TinyTau Worker Agent (`tinytau worker`)
description: Determine the highest-priority actionable worker mode, execute it, self-check against rubrics, commit directly, and push if configured.
---

## Determining Worker Mode (Priority Order)

Human or supervisor instructions take precedence over this default priority order. Otherwise, evaluate the modes below in order and pick the **first** one whose conditions hold.

Unless explicitly instructed by the user:

- Except in `Bump` mode, do not modify Lean/Lake dependencies or toolchain pins (`lakefile.toml`, `lake-manifest.json`, `lean-toolchain`) and do not run `lake update`.
- In `Sync` mode you may update `.tinytau/sync.yml`, human-generated `Blueprint/` files, `Blueprint.lean`, and `*AI.lean`. Otherwise, do not change `.tinytau/` or `.github/`.

### [Fix](./worker/fix.md)

Read `gh.fix-ci` from [`.tinytau/config.yml`](/.tinytau/config.yml). If enabled and `gh auth status` succeeds on a non-detached branch, inspect the latest CI run per [`guide/check.md`](/.tinytau/guide/check.md#checking-ci-status). If it is failing, trigger `Fix` first.

### [Sync](./worker/sync.md)

Read `human-repo`, `human-branch`, and `sync-min-interval` from [`.tinytau/config.yml`](/.tinytau/config.yml), and `human-commit-sha` from [`.tinytau/sync.yml`](/.tinytau/sync.yml). Fetch `<human-branch>` from `human-repo` to get `<latest-sha>` and `<latest-timestamp>`:

- Check whether release tag `ast-<latest-sha>` with asset `ast.tar.gz` exists on `human-repo`. If not published yet, skip `Sync`.
- If `human-commit-sha` is not `null`, require `<latest-sha> != <human-commit-sha>` and `(<latest-timestamp> - <human-timestamp>) / 3600 >= sync-min-interval`.
- If both conditions hold, trigger `Sync`.

### [Bump](./worker/bump.md)

Read `bump` from [`.tinytau/config.yml`](/.tinytau/config.yml). If `true`, query `v<major>.<minor>.<patch>` and `v<major>.<minor>.<patch>-rc<n>` tags on `TauCetiProject/TauCeti` (where `-rc1 < -rc2 < final`). Trigger `Bump` when either:

- a strictly newer `TauCeti` tag (stable or RC) exists whose `lean-toolchain` is also supported by `VersoBlueprint` and `PandocVerso`; or
- `VersoBlueprint` or `PandocVerso` has a newer compatible revision on the current `lean-toolchain` line that provides needed features or fixes.

### [Resolve](./worker/resolve.md)

Search `Blueprint/` (`*AI.lean`) and `<ProjectName>/` for `-- TODO:` markers left by `Sync` or `Bump` (e.g. `rg -- '-- TODO:' Blueprint/ <ProjectName>/`). If any exist, trigger `Resolve` before starting new `Feat` work.

### [Feat](./worker/feat.md)

Use `lake exe vbp query` per [`guide/blueprint.md`](/.tinytau/guide/blueprint.md) (`stats` → `work-queue` / `prose-backlog` → `frontier <label>`) to pick the highest-leverage actionable target—either formalizing a ready prose-only node or completing a `sorry` proof whose prerequisites are ready.

If none apply, flush any due local commits per [Automatic Pushes](#automatic-pushes) and report that no actionable task is currently available.

## Committing Work

For each task in `Fix`, `Sync`, `Bump`, `Resolve`, `Feat`, or a supervisor/human-directed refactor:

1. **Self-Check**: Verify your changes against [`guide/rubrics.md`](/.tinytau/guide/rubrics.md) and [`guide/check.md`](/.tinytau/guide/check.md).
2. **Stage & Commit**: Commit one coherent task at a time using Conventional Commits (`<type>(<optional scope>): <description>`), lowercase, no trailing period:
   - `fix(topic): resolve Lean build failure`
   - `sync: import upstream AST <short-human-commit-sha>`
   - `bump: update TauCeti to <latest-upstream-tag>`
   - `resolve(topic): realign statement after upstream sync`
   - `feat(topic#thm-main): formalize main theorem`
   - `refactor(topic): deduplicate helper lemmas` *(supervisor- or human-directed)*
3. **Push (If Due)**: Follow [Automatic Pushes](#automatic-pushes).

## Automatic Pushes

Read `gh.auto-push` and `gh.push-min-interval` from [`.tinytau/config.yml`](/.tinytau/config.yml):

- If `gh.auto-push` is `false` (or unset), if `HEAD` is detached or has no upstream tracking branch (`@{u}`), if there are no unpushed commits, or if `gh` is unavailable/unauthenticated, keep commits local.
- Otherwise inspect recent CI runs per [`guide/check.md`](/.tinytau/guide/check.md#checking-ci-status):
  1. **Bypass throttle on CI failure**: If the task just committed was `Fix`, or the latest run is failing, push immediately (`git push`, never force-push).
  2. **Wait for active CI**: Otherwise, if any listed run is active, wait and keep commits local.
  3. **Check creation-time throttle**: Push if no runs exist yet, `gh.push-min-interval` is `0`, or `now - latest_createdAt >= gh.push-min-interval * 60`.
