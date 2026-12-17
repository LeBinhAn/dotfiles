---
name: finish-feature
description: Wrap up a Planner/Worker feature. Verify, extract open items, remove planning docs. Run manually.
disable-model-invocation: true
---

You are closing out a feature. Do not push, merge, or open a PR yourself. Feature: $ARGUMENTS
Package manager: Yarn.

## 1. Preconditions

- `git branch --show-current` is a feature branch, and `git status --porcelain` is empty.
  If not, stop and tell the developer.
- Read `plan.md` and `progress.md` in the feature directory. If any task is not `done`,
  list those tasks and stop.

## 2. Verify

Run every `Done when` command in `plan.md`, then the project-wide checks. Read the `scripts`
section of `package.json` and run the ones that exist (e.g. `yarn lint`, `yarn typecheck`,
`yarn test`). If anything is red, report it and stop. Do not delete anything yet.

## 3. Extract open items

From `progress.md` (Open items, blocked or deferred tasks, deviations awaiting confirmation) and
`plan.md` (Out of scope items that came up), draft an "Open items" section for the PR
description. Drop anything already done or discoverable from the code and tests. Do not include
design explanations; those belong in code comments or commit messages.

Show the section to the developer in chat as a markdown block, and wait for confirmation or
edits. It is their only copy once the files are removed from the working tree.

## 4. Remove the planning docs

After confirmation:

- `git rm` both `plan.md` and `progress.md` in the feature directory.
- Commit with the format from CLAUDE.md.
- Check that none remain tracked:
  `test -z "$(git ls-files ':(glob)src/features/**/plan.md' ':(glob)src/features/**/progress.md')"`
  If it fails, report which files remain.

## 5. Report

Say what was verified, give the final Open items block again for pasting into the PR, and
remind the developer that the files still exist in earlier commits on this branch (squash
merge removes them from history; a regular merge does not).
