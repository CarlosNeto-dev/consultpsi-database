# Contributing

How Carlos Neto (Neto) and Eduarda Sorrentino work on this repository.

This file is a checklist. Do the steps in order. Every step is one action.
After most steps there is a line **You should see:** — if you see something
else, stop and read [Troubleshooting](#troubleshooting).

- Repository: https://github.com/CarlosNeto-dev/consultpsi-database
- Project board: https://github.com/users/CarlosNeto-dev/projects/4 ("Consultpsi Database Projects")

## The whole flow in one line

Issue → branch → small commits → local test → pull request → review → merge → (at the end) release.

## Rules that never change

1. Nobody pushes directly to `main`. Every change goes through a pull request (PR).
2. One issue = one branch = one pull request.
3. Every PR needs **1 approval** from the other person. You cannot approve your own PR.
4. Merge only with **Create a merge commit**. Never "Squash and merge", never "Rebase and merge".
5. Never `git push --force`, never `git push --force-with-lease`, never `git rebase` on a branch that is already on GitHub.
6. Never commit `docker/.env` (it holds your password).
7. Every SQL script must be idempotent: running it twice gives the same result.

## Words used here

| Word | Meaning |
|---|---|
| Issue | A task written on GitHub, with a number (`#5`). |
| Epic | A big issue (label `father`) that only groups other issues. Nobody works on it directly. |
| Sub-issue | A normal task (label `son`). It has exactly one parent epic. |
| Branch | Your own copy of the code, where you work without touching `main`. |
| Pull request (PR) | A request to put your branch into `main`. It is where the review happens. |
| Card | The issue as it appears on the project board. Its **Status** is the column. |

---

## Step 0 — One-time setup (do this once per computer)

Commands are the same in PowerShell and Git Bash unless two versions are shown.

0.1. **Eduarda only:** open https://github.com/CarlosNeto-dev/consultpsi-database/invitations and click **Accept invitation**.
   You should see: the repository page with the **Code** tab.

0.2. Install Git, Docker Desktop and Cursor (or VS Code). In the editor, install the **Dev Containers** extension.

0.3. Open a terminal and check the tools:

```text
git --version
docker --version
docker compose version
```

   You should see: three lines, each with a version number.

0.4. Go to the folder where you keep projects.

   PowerShell:
   ```powershell
   cd $HOME\Documents
   ```
   Git Bash:
   ```bash
   cd ~/Documents
   ```

0.5. Clone the repository:

```text
git clone https://github.com/CarlosNeto-dev/consultpsi-database.git
```

   You should see: `Cloning into 'consultpsi-database'...` and then `done.`

0.6. Enter the folder:

```text
cd consultpsi-database
```

0.7. Tell Git who you are (use your real name and an email that is listed and verified at https://github.com/settings/emails):

```text
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

0.8. Check it:

```text
git config user.name
git config user.email
```

   You should see: your name and your email.

0.9. Enter the Docker folder:

```text
cd docker
```

0.10. Create your private settings file from the example.

   PowerShell:
   ```powershell
   Copy-Item .env.example .env
   ```
   Git Bash:
   ```bash
   cp .env.example .env
   ```

0.11. Open `docker/.env` in the editor. Change `POSTGRES_PASSWORD=change-me` to a password of your choice. Do not change the other lines (`POSTGRES_DB` must stay `db_consultpsi`). Save the file.

0.12. Open Docker Desktop and wait until it says **Engine running**.

0.13. Start the containers:

```text
docker compose up -d
```

   You should see: lines ending with `Container postgres-db  Healthy` and `Container postgres-workspace  Started`. The first time can take a few minutes (it builds the workspace image and loads the project).

0.14. Check that both containers are running:

```text
docker compose ps
```

   You should see: `postgres-db` with status `Up ... (healthy)` and `postgres-workspace` with status `Up`.

0.15. Go back to the repository root:

```text
cd ..
```

Setup is done. From now on, always start at Step 1.

---

## Step 1 — Pick or create the issue

1.1. Open the board https://github.com/users/CarlosNeto-dev/projects/4 and click the view **Son's View**.

1.2. Look in the **To do** column for a card assigned to you.
   - Found one? Open it, note its number (for example `#5`) and go to 1.11.
   - None? Continue with 1.3 to create one.

1.3. Open https://github.com/CarlosNeto-dev/consultpsi-database/issues/new/choose

1.4. Click **Get started** next to the right template:

| Template | Use it when |
|---|---|
| **Feature request** | something new: SQL, a script, docs, tooling, CI |
| **Bug report** | something that worked is now broken, or data is wrong |
| **Epic** | a whole new big part of the project. Ask the other person first; this is rare. |

1.5. Write the title in English, starting with a verb. Example: `Add audit trigger on prontuarios`. If the box already contains `[Feature] ` or `[Bug] `, delete it.

1.6. Fill every section of the template. If a section does not apply, write `None`.

1.7. In the right sidebar, under **Assignees**, click **assign yourself**.

1.8. In the right sidebar, under **Labels**, check that `son` is there (plus `enhancement` or `bug`). An epic has only `father`.

1.9. In the right sidebar, under **Projects**, choose **Consultpsi Database Projects**.

1.10. Click **Create** (older screens: **Submit new issue**).
   You should see: the issue page with its number in the title, for example `#25`. Write this number down; the next steps call it `N`.

1.11. In the issue sidebar, under **Relationships**, click **Parent issue** and choose the epic:

| Epic | For work on |
|---|---|
| #20 Epic: production database (db_consultpsi) | `prod/`, production queries, the audit trigger |
| #21 Epic: staging and data warehouse (db_consultpsi_hml) | `hml/`, star schema, ETL, analytics queries |
| #22 Epic: tooling, docs and v1.0.0 delivery | Docker, CI, README, CONTRIBUTING, the release |

   Terminal alternative: `gh issue edit N --parent 20` (replace `N` and `20`).

1.12. In the issue sidebar, under **Projects → Consultpsi Database Projects**, set **Status** to **To do** (if it is empty).

1.13. **Neto only:** do the planning poker below before Step 2.

### Planning poker (Neto's issues only)

1. Open the board view **Poker (Neto)**.
2. Read the issue once, top to bottom.
3. Each voter (Neto and one other person) picks one card in secret and writes it down: `0.5` `1` `2` `3` `5` `8` `13` `?` (hours).
4. Both show their card at the same time.
5. Same card, or neighbour cards (for example `1` and `2`): use the higher one. Go to 8.
6. Cards far apart: each person says in one sentence why. Vote again (at most 3 rounds).
7. `?` means the issue is unclear: improve the issue text first. `13` means the issue is too big: split it into two issues.
8. In the issue sidebar, set **Estimate (h)** to the final number.

The estimate is the work you expect, not a safety margin. Epics never get an estimate (their hours are the sum of their sub-issues).

---

## Step 2 — Create the branch

2.1. Choose the branch type:

| Prefix | Use it for |
|---|---|
| `feature/` | new SQL, scripts or project behaviour |
| `fix/` | a bug in something that already exists |
| `chore/` | docs, tooling, CI, repository settings |

2.2. Build the name: `<type>/<issue-number>-<two-to-four-words>`, lower case, English, words joined with `-`.
   Example for issue #5: `feature/5-audit-trigger`.

2.3. Open a terminal at the repository root (the `consultpsi-database` folder).

2.4. Go to `main`:

```text
git switch main
```

   You should see: `Switched to branch 'main'` or `Already on 'main'`.

2.5. Get the latest `main`:

```text
git pull --ff-only
```

   You should see: `Already up to date.` or a list of changed files.

2.6. Create your branch (use your name from 2.2):

```text
git switch -c feature/5-audit-trigger
```

   You should see: `Switched to a new branch 'feature/5-audit-trigger'`.

2.7. Check where you are:

```text
git branch --show-current
```

   You should see: your branch name.

2.8. On the board, set the card's **Status** to **In progress**. **Neto only:** also set **Start date** to today.

---

## Step 3 — Work and make small commits

One commit = one small idea that fits in one line. Commit often.

3.1. Edit the files.

3.2. See what changed:

```text
git status
```

   You should see: your changed files in red. Check that `docker/.env` and `*.session.sql` are **not** in the list.

3.3. Add each file by name:

```text
git add academic/bd2-final-project/prod/04_audit_trigger.sql
```

3.4. Check again:

```text
git status
```

   You should see: the file in green under `Changes to be committed`.

3.5. Commit. The first `-m` is the title; the last `-m` is the issue reference:

```text
git commit -m "feat(prod): add audit table for prontuarios" -m "Refs #5"
```

   You should see: `[feature/5-audit-trigger 1a2b3c4] feat(prod): add audit table for prontuarios`.

   To explain why, add a middle line: `git commit -m "title" -m "Why it is needed." -m "Refs #5"`.

3.6. Repeat 3.1 to 3.5 until the issue is done. The format is in [Commit messages](#commit-messages).

---

## Step 4 — Test locally

This deletes the local data of `db_consultpsi` and `db_consultpsi_hml` and loads everything again from the scripts.

4.1. Check that the containers are running:

```text
docker compose -f docker/docker-compose.yml ps
```

   You should see: `postgres-db` `(healthy)` and `postgres-workspace` `Up`. If not, run `docker compose -f docker/docker-compose.yml up -d`.

4.2. Load everything from scratch. Use **one** of these:

   Inside the dev container terminal (Cursor: `Ctrl+Shift+P` → **Dev Containers: Reopen in Container**, then open a terminal):
   ```bash
   bash academic/bd2-final-project/scripts/reset-and-load.sh
   ```
   PowerShell (on Windows, no dev container):
   ```powershell
   docker exec postgres-workspace bash /workspace/academic/bd2-final-project/scripts/reset-and-load.sh
   ```
   Git Bash (on Windows, no dev container):
   ```bash
   MSYS_NO_PATHCONV=1 docker exec postgres-workspace bash /workspace/academic/bd2-final-project/scripts/reset-and-load.sh
   ```

   You should see: one line per file (`==> [db_consultpsi] 01_...`) and, at the end,
   `==> done: db_consultpsi (production) and db_consultpsi_hml (staging) are loaded`.

4.3. Run the load a second time (this proves the scripts are idempotent). Same as 4.2, but with `load.sh` instead of `reset-and-load.sh`.

   You should see: the same `==> done: ...` line.

4.4. If any line starts with `ERROR:`, stop. Fix the script, commit (Step 3) and run 4.2 again.

4.5. Docs-only change? Skip Step 4 and tick **Not applicable** in the PR.

4.6. No Docker on this computer? Follow **Run without Docker** in the [README](README.md) (PostgreSQL 16 installed locally, Git Bash, `FDW_HOST=localhost`) and run the same `reset-and-load.sh` and `load.sh`. The pull request checks **load** (Docker mode) and **load-tcp** (local mode) test both ways.

---

## Step 5 — Push and open the pull request

5.1. Send your branch to GitHub (first time):

```text
git push -u origin feature/5-audit-trigger
```

   You should see: a line `Create a pull request for 'feature/5-audit-trigger' on GitHub by visiting:` followed by a link. Later pushes on this branch are just `git push`.

5.2. Open that link (`Ctrl+click`), or open the repository page and click **Compare & pull request** in the yellow bar.

5.3. Check the bar at the top: `base: main` ← `compare: feature/5-audit-trigger`. The base must be `main`.

5.4. Title: the same format as a commit title. Example: `feat(prod): add audit trigger on prontuarios`.

5.5. Description: write `Closes #5` (your issue number) on the **first line**. Then fill the template and tick the boxes you did (`[x]`).

5.6. In the sidebar, under **Reviewers**, choose the other person (`eduardasorrentino` or `CarlosNeto-dev`).

5.7. In the sidebar, under **Assignees**, click **assign yourself**.

5.8. Click **Create pull request**.
   You should see: the PR page with a green **Open** label and, at the bottom, the check **SQL scripts / load** running.

5.9. In the PR sidebar, under **Development**, check that your issue is listed. If not, `Closes #5` is missing or misspelled: click **...** → **Edit** on the description and fix it.

5.10. On the board, set the issue card's **Status** to **In Review**.

5.11. Wait for the check. You should see: a green check mark and **All checks have passed**. Red? See [CI is red](#ci-is-red).

   Terminal alternative for 5.2 to 5.8: `gh pr create --base main --web` (opens the same form in the browser).

---

## Step 6 — Review

### If you are the reviewer

6.1. Open the PR and read the description: which issue does it close?

6.2. Click the **Files changed** tab.

6.3. Read every file. Check:
   - it does what the issue asks, and nothing else;
   - the check **SQL scripts / load** is green;
   - SQL scripts are idempotent and numbered (`01_`, `02_`...);
   - names follow [Language](#language);
   - no passwords or `.env`.

6.4. To comment on a line: move the mouse over it, click the blue **+**, write the comment, click **Start a review** (first comment) or **Add review comment** (next ones).

6.5. (Optional) Test it on your computer: `git fetch origin`, then `git switch feature/5-audit-trigger`, then Step 4, then `git switch main`.

6.6. Click **Submit review** (top right; older screens: **Review changes**).

6.7. Write one sentence and choose one option:

| Option | Use it when |
|---|---|
| **Comment** | you only have questions |
| **Approve** | it is ready to merge |
| **Request changes** | something must be fixed before merge |

6.8. Click **Submit review**.

### If you are the author and got comments

6.9. Fix each point with a new commit on the same branch (Step 3), then `git push`.

6.10. Answer each comment: `Fixed in 1a2b3c4` (your commit id) and click **Resolve conversation**.

6.11. In the PR sidebar, under **Reviewers**, click the circular arrows next to the reviewer's name to ask for a new review.

---

## Step 7 — Update your branch with `main`

Do this only when one of these happens:
- the PR says **This branch is out-of-date with the base branch**;
- the PR says **This branch has conflicts that must be resolved**;
- your work needs something that was just merged into `main`.

### Option A — button (no conflicts)

7.1. On the PR page, click **Update branch**. If a menu opens, choose **Update with merge commit** (never "Update with rebase").

7.2. On your computer, on your branch, run `git pull`.

### Option B — terminal (always works, also for conflicts)

7.3. Go to your branch:

```text
git switch feature/5-audit-trigger
```

7.4. Download the latest state from GitHub:

```text
git fetch origin
```

7.5. Merge `main` into your branch:

```text
git merge origin/main --no-edit
```

   You should see: `Merge made by the 'ort' strategy.` or `Already up to date.` If you see `CONFLICT`, go to [Merge conflict](#merge-conflict).

7.6. Run Step 4 again.

7.7. Send it:

```text
git push
```

If your branch was created from another branch that is still an open PR, merge that PR first, then update yours with 7.3 to 7.7.

---

## Step 8 — Merge

The **author** merges, only when the PR shows all three: **Changes approved**, **All checks have passed**, **No conflicts with base branch**.

8.1. At the bottom of the PR, click the small arrow next to the green button and choose **Create a merge commit**.

8.2. Click **Merge pull request**.

8.3. Click **Confirm merge**.
   You should see: a purple **Merged** label.

8.4. Click **Delete branch**. (If you see **Restore branch** instead, it was already deleted; do nothing.)

8.5. Open the issue.
   You should see: **Closed** and "closed this as completed in #<PR number>". Still open? See [Forgot Closes #N](#forgot-closes-n).

8.6. On the board, check that the card is in **Done** (this is automatic). If it is not, move it to **Done** now. Never move a card to **Done** before the merge: that can close the issue.

8.7. **Neto only:** set **Time spent (h)** to the real hours you worked, rounded to 0.5.

   Terminal alternative for 8.1 to 8.4: `gh pr merge <PR number> --merge --delete-branch`.

---

## Step 9 — After the merge (on your computer)

9.1. Go to `main`:

```text
git switch main
```

9.2. Get the merge:

```text
git pull --ff-only
```

   You should see: the files of your PR in the list.

9.3. Delete your local branch:

```text
git branch -d feature/5-audit-trigger
```

   You should see: `Deleted branch feature/5-audit-trigger (was 1a2b3c4).`
   - `branch ... not found`: it was already deleted. Fine.
   - `not fully merged`: stop. Run 9.2 again. Never use `-D`.

9.4. Clean old branch names that GitHub already deleted:

```text
git fetch --prune
```

9.5. Next task: go back to Step 1.

---

## Step 10 — Release

### v1.0.0 (delivery to the course)

Do this only when every sub-issue of the delivery is closed (except the release issue #24) and the check on `main` is green.

10.1. `git switch main`

10.2. `git pull --ff-only`

10.3. Run Step 4.
   You should see: the `==> done: ...` line.

10.4. Create the tag:

```text
git tag -a v1.0.0 -m "v1.0.0: BD2 final project delivery"
```

10.5. Send the tag:

```text
git push origin v1.0.0
```

   You should see: `* [new tag]  v1.0.0 -> v1.0.0`.

10.6. Open https://github.com/CarlosNeto-dev/consultpsi-database/releases/new

10.7. In **Choose a tag**, pick `v1.0.0`. Title: `v1.0.0`.

10.8. Click **Generate release notes** and read the text.

10.9. Click **Publish release**.
   You should see: the release page with the **Latest** label.

   Terminal alternative for 10.6 to 10.9: `gh release create v1.0.0 --verify-tag --title "v1.0.0" --generate-notes`.

10.10. Close issue #24 with the comment `Released: <link of the release page>`.

10.11. Close the epics #20, #21 and #22 by hand.

10.12. Send the release page link to the professor.

### v1.0.1 and later (fixes after delivery)

1. Create a **Bug report** issue (Step 1).
2. Branch `fix/<number>-<words>` (Step 2), then Steps 3 to 9 as usual.
3. After the merge, do 10.1 to 10.9 with `v1.0.1` (next fix: `v1.0.2`). A new feature after delivery uses `v1.1.0`.
4. A published tag is never moved or deleted. A mistake in a release is fixed with a new version.

---

## Troubleshooting

### CI is red

1. On the PR, click **Details** next to **SQL scripts / load**.
2. Click the red step and read the last red lines (usually `ERROR: ...` with a file name).
3. Run Step 4 on your computer. You should see the same error.
4. Fix it, commit (Step 3), `git push`. The check runs again by itself.

### Merge conflict

1. After `git merge origin/main --no-edit` you see `CONFLICT (content): Merge conflict in <file>`.
2. Run `git status`. The files under `both modified` have conflicts.
3. Open one file. Find the block between `<<<<<<<` and `>>>>>>>`. The part above `=======` is yours; the part below is from `main`.
4. Edit it so that it keeps what both sides need. Delete the three marker lines.
5. `git add <file>`. Repeat 3 to 5 for every file.
6. `git commit --no-edit`
7. Run Step 4, then `git push`.
8. Lost? Run `git merge --abort` (it goes back to before the merge) and ask the other person.

### Forgot `Closes #N`

- PR not merged yet: edit the PR description and add `Closes #N` on the first line.
- PR already merged: open the issue, write `Done in #<PR number>`, click **Close issue**. Check that the card is in **Done**.

### Wrong parent epic

1. Open the issue. In **Relationships**, remove the current parent, then choose the right one.
2. Terminal: `gh issue edit N --remove-parent` and then `gh issue edit N --parent <epic number>`.
3. Keep the `son` label. If the issue has become an epic itself, swap `son` for `father`.

### `$'\r': command not found` when running a script

The file was saved with Windows line endings. Run `git add --renormalize .`, then commit. `.gitattributes` keeps `.sh` and `.sql` files with LF.

### The database is empty or `database "db_consultpsi" does not exist`

The data volume is older than the init scripts. In the `docker` folder run `docker compose down -v` (this **deletes** the local data), then `docker compose up -d`.

### The merge button is grey and says "Review required"

The PR needs one approval from the other person. Ask them for a review (Step 6).

---

## Reference

### Epics and sub-issues

| Level | Label | What it is |
|---|---|---|
| **Epic** (parent) | `father` | A big part of the project. Never implemented directly: it groups sub-issues and shows their progress. Created with the **Epic** template. |
| **Sub-issue** (child) | `son` | A concrete task with one branch and one pull request. Created with the **Feature request** or **Bug report** template. |

- Every issue has exactly one of the two labels. The templates add it.
- Every sub-issue has exactly one parent epic.
- Epics have no estimate and are closed by hand after the release.
- Board views: **Son's View** (`label:son`), **Father's view** (`label:father`), **Poker (Neto)** (`label:son assignee:@me`).
- Board status: **To do** → **In progress** (branch created) → **In Review** (PR open) → **Done** (PR merged).

### Commit messages

[Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/), in English:

```text
<type>(<scope>): <what changed, imperative, lower case>

<why, if it is not obvious>

Refs #<issue-number>
```

- **Types:** `feat`, `fix`, `docs`, `chore`, `ci`, `refactor`, `test`.
- **Scopes:** `prod`, `hml`, `queries`, `docker`, `scripts`, `docs`, `ci`.
- Example: `feat(hml): add staging views over production`.
- In commits, write `Refs #N`. `Closes #N` goes in the PR description.

### Language

- Docs, file names, folder names and commit messages: **English**.
- SQL identifiers (tables, columns, views, procedures) and SQL comments: **Portuguese**, because the domain and the course are Brazilian.

### SQL scripts

- They live in `academic/bd2-final-project/`: `prod/` runs on the production database (`db_consultpsi`), `hml/` on the staging database (`db_consultpsi_hml`), and `queries/` holds the course queries.
- Files run in name order (`01_`, `02_`...), so the number defines the order.
- **Every script must be idempotent:** running it twice gives the same result (`IF NOT EXISTS`, `CREATE OR REPLACE`, `ON CONFLICT`, `TRUNCATE ... RESTART IDENTITY`).
- Before opening a PR, load everything from scratch (Step 4). The **SQL scripts** check on the pull request does the same: it loads from an empty database, loads again, and checks the data.

### Releases

- The version delivered to the course is the tag `v1.0.0`, with a GitHub Release.
- Fixes after delivery go through a `fix/` branch and a new tag (`v1.0.1`, ...). New features after delivery use `v1.1.0`.
- A published tag is never moved.
