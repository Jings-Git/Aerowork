# AeroWorks Codex Instructions

## Project
- Game: AeroWorks, a single-player aircraft manufacturing and business simulation.
- Engine: Godot 4.8.
- Language: GDScript.
- Target: desktop PC; 2D management UI + 3D aircraft/factory scenes.

## General rules
- Read the existing project before changing anything.
- Preserve existing working scenes, scripts, project settings, and user-created assets.
- Never rewrite or delete a complete file merely to make a small change.
- Do not move or rename existing files unless explicitly requested.
- Make the smallest coherent change that completes the requested task.
- Do not implement future systems unless the current task explicitly asks for them.
- Do not add plugins, external packages, assets, or network dependencies without approval.
- Do not invent real-world aircraft specifications. Mark prototype values as fictional game-balance values.
- Keep gameplay data separate from visual meshes and scenes.
- Use Resources/data definitions for aircraft and component specifications; use scripts for calculations and rules.
- Avoid oversized global singletons. Keep domain logic in the appropriate module.

## GDScript style
- Use tabs for indentation consistently with the existing project.
- Use static typing where it improves clarity.
- Use clear names in snake_case for scripts and variables.
- Use PascalCase for class names and custom Resource class names.
- Avoid giant scripts. Split UI, data, geometry, calculation, and validation responsibilities.
- Do not use negative scale to mirror left/right engine geometry. Use the same model orientation and place instances at symmetric positions.

## Aircraft design constraints
- First platform is AW-R, a fictional regional jet platform.
- Initial design is modular with limited parameterization.
- Fuselage length changes should preserve cockpit/nose and tail proportions; prefer adjusting a central fuselage section.
- Cabin windows and seat rows are generated from the fuselage configuration.
- Wing consists of root, extension, and wingtip sections.
- Engine positions are fixed relative to the fuselage for the first version; wing extension changes must not move the engines.
- Tail and landing gear can remain fixed modules in the first version.
- Engine selection uses predefined fictional engine models.

## Engineering and data integrity
- Predicted, measured, and declared performance values must be stored separately.
- Untested metrics must not show a measured-vs-predicted difference.
- Delivered batch specification sheets are immutable historical snapshots.
- New test results may inform future batches but must not rewrite a delivered batch's declaration.
- Keep performance formulas centralized and documented. Do not duplicate formula logic in UI scripts.
- Validation warnings must be explainable; do not silently block saving a design draft.

## Workflow for every task
1. Summarize the existing relevant files and the intended change.
2. State which files will be created or modified.
3. Implement only the requested scope.
4. Run available Godot parse/import/headless checks if the executable is available.
5. Report checks that passed, checks not run, and any remaining manual Godot-editor verification.
6. Do not claim that the game runs unless it was actually tested.

## Codex PreToolUse hook (Windows)
- Before each supported tool call, `.codex/hooks/pre_tool_use.py` reads `%USERPROFILE%\.codex\AGENTS.md` if present, then supplies those instructions followed by this required file as context.
- If this file is missing, restore it outside the blocked session. Keep both files readable as UTF-8.
- Review `.codex/hooks.json` and the script before trusting the hook. Update the absolute Windows paths if the checkout or Python runtime moves.

### Internationalization & Localization

AeroWorks shall use English as its primary development language, default application language, and fallback language.

- All standard UI nodes must use English as the default value of their text properties.
- Prefer Godot's native Automatic Translation mechanism.
- Child UI nodes must inherit the Auto Translate Mode of their parent nodes by default.
- Use the original English text as the translation key for standard static UI text whenever practical.
- All newly introduced translatable text must be registered in the corresponding module's translation table.
- Use stable, independent translation keys for complex dynamic text, engineering warnings, and long-form descriptions.
- Use Godot's `TranslationServer` as the centralized mechanism for global language switching.
- Do not implement redundant language-switching scripts for individual UI nodes.
- Aircraft model designations, component IDs, airport codes, and raw domain data must remain language-independent and must not be translated.
- Language settings must not affect business logic, simulation results, or saved game data.
- UI layouts must accommodate variations in text length across supported languages.
- During the MVP phase, prioritize English and Simplified Chinese while preserving extensibility for additional languages.
- Do not reimplement internationalization functionality already provided by Godot.
