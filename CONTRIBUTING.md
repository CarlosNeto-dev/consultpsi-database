# Contributing

How Carlos Neto and Eduarda Sorrentino work on this repository.

## Flow

1. **Issue first.** Every change starts as an issue. Use the issue templates.
2. **One branch per issue**, created from an up-to-date `main`:

   ```bash
   git switch main
   git pull --ff-only
   git switch -c feature/<issue-number>-<short-name>
   ```

   | Prefix     | Use it for                                  |
   |------------|---------------------------------------------|
   | `feature/` | new SQL, scripts or project behaviour       |
   | `fix/`     | a bug in something that already exists      |
   | `chore/`   | docs, tooling, CI, repository settings      |

3. **Small commits** with clear messages (see below).
4. **Pull request into `main`.** Fill in the template and write `Closes #<issue-number>` in the description, so the issue closes on merge.
5. **Review.** The other person reviews and approves. Nobody pushes directly to `main`.
6. **Update before merging.** If `main` moved:
   - PR not reviewed yet: `git rebase origin/main`, then `git push --force-with-lease` (only on your own branch).
   - PR already reviewed: `git merge origin/main`, then `git push`.
7. **Merge with "Create a merge commit"**, so every commit and its author stay visible in `main`. Then delete the branch.

## Commit messages

[Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/), in English:

```text
<type>(<scope>): <what changed, imperative, lower case>

<why, if it is not obvious>

Refs #<issue-number>
```

- **Types:** `feat`, `fix`, `docs`, `chore`, `ci`, `refactor`, `test`.
- **Scopes:** `prod`, `hml`, `queries`, `docker`, `scripts`, `docs`, `ci`.

Example: `feat(hml): add staging views over production`.

## Language

- Docs, file names, folder names and commit messages: **English**.
- SQL identifiers (tables, columns, views, procedures) and SQL comments: **Portuguese**, because the domain and the course are Brazilian.

## SQL scripts

- Live in `academic/bd2-final-project/`: `prod/` runs on the production database, `hml/` on the staging database, `queries/` are the course queries.
- Files run in name order (`01_`, `02_`...), so the number defines the order.
- **Every script must be idempotent:** running it twice gives the same result (`IF NOT EXISTS`, `CREATE OR REPLACE`, `ON CONFLICT`, `TRUNCATE ... RESTART IDENTITY`).
- Before opening a PR, load everything from scratch inside the dev container:

  ```bash
  bash academic/bd2-final-project/scripts/reset-and-load.sh
  ```

  The **SQL scripts** check on the pull request runs the same thing.

## Releases

The version delivered to the course is the tag `v1.0.0`. Fixes after delivery go through a `fix/` branch and a new tag (`v1.0.1`, ...). A published tag is never moved.
