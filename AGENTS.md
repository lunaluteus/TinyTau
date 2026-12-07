- Read `README.md` for an overview of TinyTau.

- Read `.tinytau/schema/` for our contract on upstream Pandoc AST sync (`pandoc.md`) and Lean/Blueprint documentation layout (`docs.md`).

- `.tinytau/prompt/` saves the workflows for the agent to follow.

  - Read `.tinytau/prompt/init.md` to guide the user through initialization of TinyTau in their local repository.
  - When user asks you to work directly, follow `.tinytau/prompt/worker.md` (with mode procedures in `.tinytau/prompt/worker/`).
  - When user asks you to supervise a worker agent, follow `.tinytau/prompt/supervisor.md` (with review guidance in `.tinytau/prompt/supervisor/`).

- `.tinytau/guide/` saves guides on VersoBlueprint states and navigation (`blueprint.md`), local Lean verification and CI checks (`check.md`), and self-checking formalization quality (`rubrics.md`).
