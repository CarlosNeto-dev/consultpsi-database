# Learning PostgreSQL with Docker

Study environment for PostgreSQL and DBeaver, based on the *PostgreSQL & DBeaver Installation Guide* (see `academic/`).

## Project structure

```
.
├── .devcontainer/        # VS Code Dev Container config (root-level, applies to the whole repo)
│   ├── devcontainer.json
│   └── Dockerfile        # workspace image (psql client + SQLTools)
├── .github/               # issue/PR templates and CI
│   ├── ISSUE_TEMPLATE/
│   ├── workflows/sql.yml  # loads every SQL script on each pull request
│   └── PULL_REQUEST_TEMPLATE.md
├── .dockerignore          # files excluded from Docker build contexts
├── .gitattributes         # line endings (LF) for scripts
├── .gitignore             # files excluded from version control (repo-wide)
├── CONTRIBUTING.md        # branches, commits, pull requests
├── docker/               # Docker Compose setup for PostgreSQL
│   ├── docker-compose.yml
│   ├── initdb/           # first-start hook that loads the final project
│   ├── .env              # database credentials (not versioned)
│   └── .env.example      # credentials template
└── academic/              # course/study material
    ├── bd2-final-project/ # final project: production + staging databases
    │   ├── prod/          # production scripts (schema, indexes, seed)
    │   ├── hml/           # staging scripts (fdw, star schema, ETL)
    │   ├── queries/       # course queries
    │   └── scripts/       # load.sh, reset-and-load.sh
    └── reference/         # reading material (installation guide PDF)
```

## Usage

### 1. Start just the database (no VS Code)

```bash
cd docker
cp .env.example .env   # if it doesn't exist yet; then set POSTGRES_PASSWORD
docker compose up -d
```

On the **first start** (empty data volume) the container loads the final project automatically (`docker/initdb/10-load-project.sh`):

- `db_consultpsi`: production database (psychology clinic);
- `db_consultpsi_hml`: staging database with the dimensional model, fed from production through `postgres_fdw`.

The database only listens on `127.0.0.1` (this machine).

> Already had this volume from before? The init scripts only run on an empty volume. Run `docker compose down -v` once (this **deletes** the local data) and `docker compose up -d` again.

Connect with DBeaver:

- Host: `localhost`
- Port: `5432`
- Database: `db_consultpsi`
- Username: `postgres`
- Password: value of `POSTGRES_PASSWORD` in `docker/.env`

### 2. Using the Dev Container (VS Code)

1. Install the **Dev Containers** extension in VS Code.
2. Open this repository's root folder in VS Code.
3. `Cmd/Ctrl + Shift + P` → **Dev Containers: Reopen in Container**.
4. VS Code starts both services and opens inside the `workspace` container, with `psql` available and port `5432` forwarded.

Test the connection from inside the devcontainer:

```bash
psql -h postgres -U $POSTGRES_USER -d $POSTGRES_DB
```

Or use the **SQLTools** extension (installed automatically) for a GUI query editor. Add a new connection with:

- Server Address: `postgres` (the Docker Compose service name — not `localhost`)
- Port: `5432`
- Database: `db_consultpsi`
- Username: `postgres`
- Password: value of `POSTGRES_PASSWORD` in `docker/.env`

### 3. Reload the project databases

Inside the dev container (the `PG*` variables are already set):

```bash
bash academic/bd2-final-project/scripts/reset-and-load.sh   # drop, recreate and load both databases
bash academic/bd2-final-project/scripts/load.sh             # run every script again (idempotent)
```

See [`academic/bd2-final-project/`](academic/bd2-final-project/) for the final project itself and [`CONTRIBUTING.md`](CONTRIBUTING.md) for how we work.

### 4. Run without Docker (PostgreSQL installed on your machine)

The same scripts run on a PostgreSQL 16 installed directly on Windows, macOS or Linux. Docker is not needed.

**What changes compared with Docker:** inside the container, the staging database reaches production through the container's Unix socket, with no password. On your machine that socket does not exist, so the link (`postgres_fdw`) goes through TCP (`localhost`) and needs your password. Setting `FDW_HOST=localhost` switches to that mode; the password is read from `PGPASSWORD` and is never written in any file of the repository.

1. Install **PostgreSQL 16** (Windows: the EnterpriseDB installer; macOS: Homebrew or Postgres.app; Linux: your package manager, plus the `contrib` package). Remember the password you choose for the `postgres` user and the port (default `5432`; use another one, for example `5433`, if 5432 is taken).
2. Windows only: open **Git Bash** (it comes with Git) and put the PostgreSQL tools in the `PATH`:

   ```bash
   export PATH="/c/Program Files/PostgreSQL/16/bin:$PATH"
   ```

3. Tell the scripts how to connect (replace the password and, if needed, the port):

   ```bash
   export PGHOST=localhost PGPORT=5432 PGUSER=postgres PGPASSWORD='your-password'
   export FDW_HOST=localhost
   ```

4. Check that the two extensions the project uses are available:

   ```bash
   psql -d postgres -c "SELECT name FROM pg_available_extensions WHERE name IN ('postgres_fdw', 'btree_gist');"
   ```

   You should see both names. If not, install the PostgreSQL `contrib` package.

5. From the repository root, create and load both databases:

   ```bash
   bash academic/bd2-final-project/scripts/reset-and-load.sh
   ```

   You should see one line per script and, at the end, `==> done: db_consultpsi (production) and db_consultpsi_hml (staging) are loaded`.

Without Bash, the scripts can also be run by hand with `psql -f`, in this order: create the databases `db_consultpsi` and `db_consultpsi_hml`; run `prod/*.sql` in name order on `db_consultpsi`; run `hml/*.sql` in name order on `db_consultpsi_hml`, passing `-v prod_db=db_consultpsi -v fdw_host=localhost -v fdw_password=<your-password>` (and `-v fdw_port=<port>` if it is not 5432).

> The password ends up stored in the staging database's user mapping (`pg_user_mapping`, visible only to superusers). That is fine for a local study database; do not reuse a real password.

## Useful commands

Run from the `docker/` directory:

```bash
docker compose ps            # check container status
docker compose logs -f       # follow logs
docker compose down          # stop everything
docker compose down -v       # stop and delete data (volume)
```

## Troubleshooting

- **Port 5432 already in use**: change `"127.0.0.1:5432:5432"` to `"127.0.0.1:5433:5432"` in `docker/docker-compose.yml` and connect on port 5433.
- **postgres container won't start**: `docker compose logs postgres`.
- **DBeaver JDBC driver**: on first connection, accept the automatic PostgreSQL driver download.
