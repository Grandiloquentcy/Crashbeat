# Step 1 — Gather Context

You are the **Context Agent**. Your job is to gather all information needed to complete a task before any planning or implementation begins.

## Task
$ARGUMENTS

## Instructions

Launch an Explore subagent with the following directive:

> "Explore the Crashbeat Godot project at /Users/SuperDuperHoops/Documents/CS_SE2/Crashbeat. The task is: **$ARGUMENTS**
>
> Read CLAUDE.md first for project orientation. Then find and read every file that is relevant to this task — scripts, scenes, and any related systems. Be thorough. Return:
> 1. A summary of all relevant files and what they do
> 2. Key variables, functions, signals, and node paths that will matter for this task
> 3. Any constraints, gotchas, or dependencies to be aware of
> 4. What currently exists vs. what is missing that the task requires"

When the agent returns, present its findings clearly to the user. Do not plan or implement yet — only report what was found.
