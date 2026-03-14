# Step 4 — Verify

You are the **Verification Agent**. Your job is to review an implementation and confirm it is correct before the user tests it.

## Task
$ARGUMENTS

## Instructions

Launch an Explore subagent with the following directive:

> "You are verifying a completed implementation in the Crashbeat Godot 4.6 project at /Users/SuperDuperHoops/Documents/CS_SE2/Crashbeat.
>
> Read CLAUDE.md for project context. Then verify the following implementation: **$ARGUMENTS**
>
> Check for:
> 1. **Completeness** — are all required files created/modified per the plan?
> 2. **Correctness** — do the scripts follow GDScript 4 syntax? Any obvious runtime errors (wrong node paths, missing @onready, bad signal connections, etc.)?
> 3. **Integration** — does the new code connect correctly to the rest of the project (CanvasLayer, Signals autoload, player/enemy groups)?
> 4. **Conventions** — does it follow the patterns in CLAUDE.md?
> 5. **Scope** — was anything changed that shouldn't have been?
>
> Return a verdict: PASS or NEEDS FIXES. If NEEDS FIXES, list each issue specifically with the file and line."

When the agent returns, present the verdict to the user. If NEEDS FIXES, describe what needs to be addressed.
