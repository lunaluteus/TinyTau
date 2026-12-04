# Initialize TinyTau

Follow the [README](../../README.md#verify-and-build-locally) to install the tools and build the example from the repository root. Use the checked-in Lake project and Lean toolchain.

For a new project based on the example:

1. In your copy, set the publisher repository and its branch or tag in [the configuration](../config.json). Publish the first release according to the [bundle specification](../../docs/pandoc-ast-prototype.md#published-bundle).
2. Remove the sample [Lean companion](../../TinyTauBlueprint/Chapters/Notes-ai.lean) before the first sync. If your first bundle also contains `notes.json`, the sync would otherwise attach that companion to your chapter.
3. [Sync](sync.md) the published release, then add your own Lean companions by following the [source rules](../schema/roadmap.md).
4. Run the [verification commands](../guide/check.md) before committing the setup.
