---
name: branch-naming
description: Choose and generate an intent-based Git branch name when starting new work or preparing a pull request in this repository.
---

# Name a Git branch by intent

Choose the prefix that best describes the main outcome.

| Prefix | Use for |
| --- | --- |
| `feature` | Add a capability, such as a language switcher. |
| `fix` | Correct a bug, regression, or incorrect content. |
| `update` | Change repository tooling, configuration, or dependencies. |
| `content` | Add or revise posts or translations. |
| `docs` | Change contributor or project documentation. |
| `refactor` | Reorganize code while preserving behavior. |

Pass the intent and a short English summary of the outcome to the script from
the repository root. Omit agent or tool names from the branch name.

```sh
branch=$(.agents/skills/branch-naming/scripts/branch-name.sh feature "Add article search")
```

The script normalizes the summary to lowercase words separated by hyphens,
validates the Git name, and prints `feature/add-article-search`.

Use the generated name when creating the branch from the intended base. Use
`origin/main` for an independent PR unless the user specifies another base.
If the name already belongs to the same work, reuse that branch. If it belongs
to unrelated work, make the summary more specific and run the script again.
When continuing an existing PR, use its current branch.

For a new branch on the current remote main, run this from the repository root:

```sh
branch=$(.agents/skills/branch-naming/scripts/branch-name.sh feature "Add article search") &&
  git switch -c "$branch" origin/main
```
