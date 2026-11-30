# Shopee Assignment 2 | O1–O5 acceptance package

O1–O4 is the user-accepted baseline (98 original files; unchanged). O5 adds test automation, traceability, and evidence capture. It does not replace or reconfigure the application. The final report and presentation are O6. The supplied preparation results are **offline only**; runtime acceptance must be recorded on your SQL Server machine.

## Quick start (Windows PowerShell)

Open a terminal in `Shopee_O1` (the folder containing `package.json`).

```powershell
python --version    # Python 3.10+ standard library only
node -v             # Node.js 22+
python TV5_AfterSales_Kien/qa/o5/run_acceptance.py
```

The offline runner verifies all 98 original SHA-256 hashes, the reference dataset, test-source coverage, backend/frontend unit tests, and JavaScript syntax. It produces a new `TV5_AfterSales_Kien/qa/o5/evidence/<run-id>/summary.md` and `summary.json` with logs. Offline success is not full acceptance.

## Full local acceptance

Prerequisites: SQL Server 2019/2022 running; classic Microsoft SQL Server command-line utility `sqlcmd` in PATH (the ODBC version supports the flags used here); an administrator connection with database-creation permissions; SQL Authentication/TCP enabled for the app; dedicated **non-admin** `shopee_app_login` already provisioned as described in `START_HERE_O1_O2_O3_O4.md`. O5 maps that login into each new App scratch database. Do not grant the app sysadmin/db_owner. Set `TV3_Purchasing_Nhan/backend/.env` with the real local server, port or instance, app login/password, encryption settings; keep it private. The runner overrides only database and API port for the main app integration test. Ensure the SQLCMD server and backend DB_SERVER point to the same SQL Server instance.

```powershell
sqlcmd -?           # confirm classic SQLCMD is installed
npm install
Push-Location TV5_AfterSales_Kien/qa/o5/browser
npm install
npx playwright install chromium
Pop-Location
python TV5_AfterSales_Kien/qa/o5/run_acceptance.py --full --server 'localhost,1433' --trust-cert
```

Use `--trust-cert` only for a trusted local development SQL Server. For a named instance, use `--server '.\SQLEXPRESS'` instead. Default administrator authentication is Windows Integrated (`-E`). If SQL authentication is needed, set `SQLCMDPASSWORD` in your local process environment without committing it, and use `--sql-user YOUR_ADMIN_LOGIN`; remove the environment variable afterward. Do not pass passwords on the command line or share `.env`. Do not run the full suite on a production server. Use `python` (or `py -3` if your installation uses the launcher).

The browser package is separate from the application workspaces. The O5 runner does not download dependencies, install software, alter the main DB, or drop databases. Browser screenshots are captured only after real browser actions. Installation creates local lockfiles; review and commit dependency locks separately if the team approves. `--full` exits nonzero if any required automated stage fails or is blocked. Run the manual checklist in `TV5_AfterSales_Kien/docs/O5_MANUAL_ACCEPTANCE.md` after a successful automated run.

## Isolation and evidence

Every full run creates three new database names `ShopeeDB_O5_<run-id>_Rules`, `_App`, `_Race`. Generated SQL files replace original scratch database identifiers, not the `ShopeeDB.Write` lock name. A preflight rejects an existing same-name database. The app is launched on a temporary localhost port, with explicit database override; health must report the unique App scratch database before any HTTP writes. Only that process is stopped by the runner. Real API and browser suites create and remove temporary SKUs. Fingerprints compare all 22 table row sets before/after SQL and app tests; identity sequence gaps are not compared. Race fixtures deliberately remain in the isolated Race DB for inspection. Never execute the generated SQL against your main `ShopeeDB`.

Evidence includes `summary.md`, `summary.json`, actual command logs, generated SQL, four fingerprint manifests (when completed), and browser screenshots. If a step fails, keep logs and use a new run; no automatic destructive reset is included. To clean up after reviewing, use SSMS to manually delete only the three exact scratch database names listed in your own `summary.json`. Do not delete the main database or other team members' scratch databases.

## Final acceptance checklist

- All automated full-run stages PASS; no FAIL, BLOCKED, or NOT_RUN.
- Review each log and confirm expected outcomes, not just counts. Review the eight browser screenshots and run the manual UI / recovery checklist.
- Keep verified evidence for O6. Before sharing, review logs and screenshots for local hostnames, paths or other information. Do not include `.env`, passwords, `node_modules`, or browser caches in submission. Scratch databases can be retained locally for inspection.
- The preparation environment has no SQL Server/sqlcmd or installed application/browser dependencies. The evidence in `TV5_AfterSales_Kien/qa/o5/evidence/preparation` records the actual offline run, not a successful SQL Server or UI execution.
