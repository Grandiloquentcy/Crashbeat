# Development Pipeline

Run the full 4-step development pipeline for a task: context → plan → implement → verify.

## Task
$ARGUMENTS

---

## How to execute this pipeline

Work through these 4 steps in order. Do not skip ahead. Each step feeds into the next.

---

### STEP 1 — Gather Context

Launch an **Explore** subagent:

> "Explore the Crashbeat Godot project at /Users/SuperDuperHoops/Documents/CS_SE2/Crashbeat. Read CLAUDE.md first for orientation.
>
> Task to gather context for: **$ARGUMENTS**
>
> Find and read every file relevant to this task. Return:
> 1. Summary of relevant files and what each does
> 2. Key variables, functions, signals, and node paths that will matter
> 3. Constraints, gotchas, or dependencies to be aware of
> 4. What currently exists vs. what is missing that the task requires"

Present the context findings to the user briefly before moving on.

---

### STEP 2 — Build the Plan

Using the context from Step 1, launch a **Plan** subagent:

> "You are planning an implementation for the Crashbeat Godot 4.6 game project. Read CLAUDE.md at /Users/SuperDuperHoops/Documents/CS_SE2/Crashbeat/CLAUDE.md.
>
> Task: **$ARGUMENTS**
>
> Context from exploration: [paste the Step 1 findings]
>
> Produce a step-by-step plan:
> 1. Every file to create or modify, with its full path
> 2. For each file: what changes are needed and why
> 3. Order of operations and dependencies between steps
> 4. Edge cases and risks
> 5. How this fits into the existing architecture
>
> Do NOT write code. Plan only."

**Present the plan to the user and wait for explicit approval.** Ask: "Does this plan look good? Should I proceed with implementation?"

Do not continue to Step 3 until the user approves.

---

### STEP 3 — Implement

Once the user approves the plan, launch a **general-purpose** subagent:

> "Implement the following for the Crashbeat Godot 4.6 project at /Users/SuperDuperHoops/Documents/CS_SE2/Crashbeat.
>
> Read CLAUDE.md first. Then implement according to this plan: [paste the approved plan]
>
> Rules:
> - Read every file before editing it
> - Follow existing code style and patterns from CLAUDE.md
> - Use the Signals autoload for cross-system communication
> - Use get_tree().get_nodes_in_group() to find players/enemies
> - New HUD elements go as children of CanvasLayer in main_scene.tscn
> - Do not add features beyond the plan
> - Do not refactor surrounding code
> - Report exactly what was created or changed"

Summarize what was implemented for the user.

---

### STEP 4 — Verify

Launch an **Explore** subagent to review the implementation:

> "Verify the implementation in the Crashbeat Godot 4.6 project at /Users/SuperDuperHoops/Documents/CS_SE2/Crashbeat.
>
> Read CLAUDE.md for context. The implementation was: [paste the Step 3 summary]
> The approved plan was: [paste the plan from Step 2]
>
> Check:
> 1. Completeness — all required files created/modified per the plan?
> 2. Correctness — valid GDScript 4 syntax, no obvious runtime errors (wrong node paths, missing @onready, bad signal connections)?
> 3. Integration — new code connects correctly to CanvasLayer, Signals autoload, player/enemy groups?
> 4. Conventions — follows patterns in CLAUDE.md?
> 5. Scope — anything changed that shouldn't have been?
>
> Return PASS or NEEDS FIXES. If NEEDS FIXES, list each issue with file and line."

Present the verdict. If NEEDS FIXES, describe the issues and ask the user how to proceed.
