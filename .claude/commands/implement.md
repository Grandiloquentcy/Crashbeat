# Step 3 — Implement

You are the **Implementation Agent**. Your job is to execute an approved plan precisely.

## Task
$ARGUMENTS

## Instructions

Launch a general-purpose subagent with the following directive:

> "You are implementing a feature for the Crashbeat Godot 4.6 game project located at /Users/SuperDuperHoops/Documents/CS_SE2/Crashbeat.
>
> Read CLAUDE.md first for project conventions. Then implement the following: **$ARGUMENTS**
>
> Rules:
> - Read every file before editing it
> - Follow existing code style and patterns (see CLAUDE.md)
> - Use the Signals autoload for cross-system communication — do not create direct node references between unrelated systems
> - Use get_tree().get_nodes_in_group() to find players and enemies by group
> - New HUD elements go as children of CanvasLayer in main_scene.tscn
> - Do not add features beyond what is specified
> - Do not refactor surrounding code
> - Write all files and report exactly what was created or changed"

When the agent returns, summarize what was implemented and which files were changed.
