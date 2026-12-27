# Find refactor targets

Find duplication, dead code, and structural drift across a repo or path. Run the tool for the repo's language when it runs, and search by hand when it doesn't. Skip generated, vendored, and lock files.

## Tools

Run each one without adding it to the repo: through `uvx`, `npx`, or `go run`.

| Finds                      | Language | Command                                                   |
| -------------------------- | -------- | --------------------------------------------------------- |
| Copied blocks              | Any      | `npx jscpd --min-lines 5 --reporters console <path>`      |
| Copied blocks              | Python   | `uvx pylint --disable=all --enable=duplicate-code <path>` |
| Unused code                | Python   | `uvx vulture <path> --min-confidence 80`                  |
| Unused dependencies        | Python   | `uvx deptry <path>`                                       |
| Unused code, deps, exports | JS, TS   | `npx knip`                                                |
| Unused code                | Go       | `go run golang.org/x/tools/cmd/deadcode@latest ./...`     |

When no tool runs (no network, no runtime), search by hand:

- **Duplication:** grep for each function's name and its distinctive lines across the repo. Two definitions with the same body are a duplicate.
- **Dead code:** for each function, class, and module, grep for its name outside its own definition. No caller means it's a candidate.

## Structural drift

Drift is structure that no longer matches the code after a move, rename, or delete. No tool reports it, so check it by hand after any restructure, and whenever you look for targets:

- **Tests named for the wrong thing.** Each test file should name what it tests. List the test files with `git ls-files`, and check each file's name and header comment against the script, module, or config it runs. A file named for a deleted or renamed script is drift.
- **Tests in the wrong file.** A test that never runs the file's subject, such as a config check inside a script's tests, belongs with the other tests for what it reads. It may also be paying for setup it doesn't use.
- **Tests that repeat each other.** After a merge or a move, two tests can assert the same behavior through the same entry point. Keep the more specific one.
- **References to old names.** For every path deleted or renamed, run `git grep -n <old-name>` across code, comments, docs, and config, such as `.gitignore`, CI, and the README.

## Confirm each finding

A tool's hit is a candidate, not a fact. Read the code before you list it:

- Dead code may still be reached by name: a CLI entry point, a plugin registry, reflection, a public API that other repos import, or a test fixture. Keep it when any of those apply.
- Duplication is worth merging only when the copies change for the same reason. Two blocks that look alike but serve different rules stay apart.
- Before you delete a repeated test, prove the other one covers it: break the behavior, and watch the remaining test go red. See `agent-tools:testing`.

## Output

List each confirmed finding as `path:line`, with what it is and its size in lines, the biggest first. Duplicates name every copy.
