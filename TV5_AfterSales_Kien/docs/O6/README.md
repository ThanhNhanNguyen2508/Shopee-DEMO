# Final package navigation and reproducibility

Open the repository root `START_HERE_O1_O2_O3_O4_O5_O6.md` first. All file paths below are relative to the project root (`Shopee_O1`).

| Output | Entry point | What it contains |
|---|---|---|
| O1 | `shared/sql/build_all.sql` | Schema, constraints, supporting procedures, views, triggers and permissions |
| O2 | `shared/sql/seed_all.sql` | Synthetic fixture, 253 expected rows over 22 tables |
| O3 | `shared/sql/install_o3.sql` | Five graded procedures, two cursor functions; two main triggers inherited from O1 |
| O4 | `package.json` | Node/Express/mssql backend and React/Vite frontend |
| O5 | `TV5_AfterSales_Kien/qa/o5/run_acceptance.py` | Offline and full regression, SQL tests, concurrency, API and browser tests |
| O6 | `TV5_AfterSales_Kien/docs/O6/` | Report, slides, demo guide, contribution record and acceptance documentation |

## Fresh installation

1. Install SQL Server Database Engine 2019/2022 and SSMS. In SSMS, open `shared/sql/build_o1_o2_o3.sql`, enable Query > SQLCMD Mode and execute. Do not overwrite an existing populated database. Run `shared/sql/verify_o3.sql` and `shared/sql/08_seed_tests/01_verify_o2.sql` on a fresh seed.
2. Follow `START_HERE_O1_O2_O3_O4.md` for SQL Authentication and local TCP/IP setup. Create a dedicated SQL login `shopee_app_login` with a strong local password and run `TV3_Purchasing_Nhan/sql/11_application/01_map_app_login.sql` as an administrator. Do not give the app administrator rights.
3. Install Node.js 22+ and run the following from the project root in PowerShell. If `TV3_Purchasing_Nhan/backend/.env` already exists, edit rather than overwrite it.

```powershell
Copy-Item TV3_Purchasing_Nhan/backend/.env.example TV3_Purchasing_Nhan/backend/.env
notepad TV3_Purchasing_Nhan/backend/.env
npm install
npm run build
npm start
```

Use the actual server/port (or instance), `ShopeeDB`, the dedicated login and its password. Keep `.env` private. A self-signed certificate trust setting is for trusted local development only. Open http://127.0.0.1:3001, then confirm http://127.0.0.1:3001/api/health. For development, use `npm run dev:api` and `npm run dev:web` in two terminals.

## Tests

The offline command is `python TV5_AfterSales_Kien/qa/o5/run_acceptance.py`. Full testing needs Python 3.10+, classic SQLCMD, local SQL Server, application dependencies and Chromium. Install the separate browser dependencies as described in the O5 guide. Use:

```powershell
python TV5_AfterSales_Kien/qa/o5/run_acceptance.py --full --server 'localhost,1433' --trust-cert
```

Use the actual administrator connection target. Default SQLCMD auth is Windows Integrated; see the O5 guide for SQL authentication. Full tests create isolated scratch databases; do not run on production. No automatic database drop is performed. Inspect the new run's summary and logs, then complete the manual acceptance checklist. No local credentials, dependency cache or runtime screenshots are bundled in O6.

## Detailed source references

`shared/docs/DECISIONS.md`, `RULE_COVERAGE.md`, `SQL_CONTRACTS.md`, `O2_DATASET.md`, `O3_SQL_CONTRACTS.md`, `O4_API_CONTRACT.md` and `O5_TEST_MATRIX.md` remain authoritative for exact implementation details. Original assignment and plan documents are copied into `TV5_AfterSales_Kien/docs/O6/references/`. Earlier guides are retained unchanged as historical stage records; this new README and root entry point are the cumulative navigation documents.
