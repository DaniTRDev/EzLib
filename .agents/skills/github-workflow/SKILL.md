---
name: github-workflow
description: >-
  Use for all Git and GitHub operations in EzLib: creating a local branch
  forked from the current branch, staging and committing changes cleanly,
  pushing to origin, and opening a Pull Request.
---

# EzLib GitHub Workflow Skill

## Strict Branching Policy

- **Never** commit or push directly to `master` or `main`.
- Always fork a new local branch from the current base branch before making edits.
- Name branches `<type>/<short-kebab-description>` where `<type>` is one of: `feat`, `fix`, `docs`, `refactor`, `chore`, `remove`.

## Step-by-Step Workflow

1. **Inspect state and record base branch**:
   ```powershell
   git branch --show-current
   git status --short
   ```
   Note any pre-existing untracked files so they are never accidentally staged or deleted.

2. **Fork a local branch from the current branch**:
   ```powershell
   git checkout -b <type>/<short-kebab-description>
   ```

3. **Implement, document, and verify**:
   - Make edits following `../ezlib-editing/SKILL.md`.
   - Update both internal and external documentation following `../ezlib-documentation/SKILL.md`.
   - Run the build verification check.

4. **Stage explicitly and inspect diff**:
   Never run blind `git add -A` when untracked IDE or test artifacts exist.
   ```powershell
   git add <explicit paths>
   git status --short
   git diff --cached --stat
   ```

5. **Commit cleanly**:
   Write a clear, concise commit message summarizing the change:
   ```powershell
   git commit -m "<concise summary>"
   ```

6. **Push branch with upstream tracking**:
   ```powershell
   git push -u origin <branch-name>
   ```

7. **Open a Pull Request targeting `<base-branch>`**:
   - If GitHub CLI (`gh`) is installed and authenticated (`gh auth status`):
     ```powershell
     gh pr create --base <base-branch> --head <branch-name> --title "<title>" --body "<body>"
     ```
   - If `gh` is unavailable or unauthenticated: do not install tools or extract credentials. Confirm the branch exists on remote (`git ls-remote --heads origin <branch-name>`), provide the compare URL:
     `https://github.com/DaniTRDev/EzLib/compare/<base-branch>...<branch-name>?expand=1`
     and output the ready-to-paste PR title and body.

## Pull Request Template

```markdown
## Summary
- <brief summary of the change>

## Changes
- <key file/module changes>

## Documentation Updated
- [ ] Internal documentation (`<Module>/Information.md`, header/CMake doc comments)
- [ ] External documentation (`README.md`, `docs/*.md`)

## Verification
- <exact build/check commands run and their results>
```
