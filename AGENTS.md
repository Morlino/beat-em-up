
# Development Guidelines

## General
- Use Godot 4.x and GDScript.
- Follow the existing architecture.
- Read relevant existing scripts before modifying them.
- Do not rewrite working systems unnecessarily.
- Do not introduce abstractions without a concrete need.

## Code quality
- Use static typing wherever practical.
- Use descriptive variable and function names.
- Keep scripts focused.
- Avoid duplicated functionality.
- Use signals for loosely coupled communication.
- Prefer composition over large inheritance hierarchies.

## Godot
- Follow Godot naming conventions.
- Use Resources for reusable configuration data.
- Use scenes for reusable game objects.
- Avoid unnecessary Autoloads.
- Do not assume nodes exist without validating references.

## Workflow
- Implement one feature at a time.
- Explain architectural changes before implementing.
- Do not modify unrelated files.
- Report all modified files.
- Never claim something works without testing it.
- Identify anything requiring manual editor configuration.

## Important
Do not generate the entire game at once.
Prioritize maintainability and working gameplay.
