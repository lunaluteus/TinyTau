# Verification

The [README](../../README.md#verify-and-build-locally) gives the build and preview commands. The [workflow](../../.github/workflows/ci.yml) is the source of truth for the full CI checks. A sync change must pass the locked bundle comparison. A Lean change must compile without warnings or placeholders. Review the rendered site after changing the converter or the Blueprint.

Inspect CI for the current branch:

```sh
gh run list --workflow ci.yml --branch "$(git branch --show-current)" --limit 5
gh run view <run-id> --log-failed
```
