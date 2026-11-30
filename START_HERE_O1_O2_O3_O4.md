# Shopee Seller Centre — Assignment 2 | O1 + O2 + O3 + O4

CO2014 Database Systems Lab · SQL Server 2019/2022 · Node.js 22+ · Express · mssql · React · Vite

This archive adds a working application source implementation to the accepted O1–O3 package. The original database scripts, dataset, SQL contracts and tests are preserved. No database schema or business rule changes are needed. No fake data or mock mode is used in the running app. O4 covers Tasks 3.1–3.3, not a full marketplace. Actual local runtime acceptance remains required (see `TV3_Purchasing_Nhan/docs/O4_VALIDATION.md`).

## 1. Database setup

**Existing accepted database:** keep `ShopeeDB`; do not rebuild or reseed. Run `shared/sql/verify_o3.sql` if needed. Use the accepted O1–O3 guide for database verification.

**Fresh machine:** install SQL Server Database Engine and SSMS. Open `shared/sql/build_o1_o2_o3.sql`, enable Query > SQLCMD Mode and execute. It refuses a nonempty database; do not drop a database just to run the app. Run `shared/sql/verify_o3.sql` and `shared/sql/08_seed_tests/01_verify_o2.sql` on a fresh seed.

**Application connection (one-time administrator setup):**
1. In SSMS, use a dedicated local SQL Server authentication login named `shopee_app_login` with a strong password. Under Security > Logins > New Login, choose SQL Server authentication. Keep only the public server role, and do not grant admin, db_owner, db_datawriter, or shopee_writer. If SQL authentication is disabled, enable SQL Server and Windows Authentication mode in server properties and restart the instance. Do not enable remote access just for this lab.
2. Enable TCP/IP for the local SQL Server instance using SQL Server Configuration Manager, choose a local TCP port (1433 is the default example), and restart the instance if configuration changes. For named instances, a fixed port is easiest. Alternatively use DB_INSTANCE and SQL Browser. Confirm the port actually belongs to your instance. The app uses SQL authentication over TCP, not Windows integrated authentication.
3. As deployment administrator, run `TV3_Purchasing_Nhan/sql/11_application/01_map_app_login.sql` in SSMS. It maps the existing login to the existing `shopee_app` role; it does not grant DML or modify data. For scratch testing, run `02_map_app_login_scratch.sql` instead after creating `ShopeeDB_O3_Test`.
4. Create `TV3_Purchasing_Nhan/backend/.env` from `TV3_Purchasing_Nhan/backend/.env.example`. Fill in DB_SERVER, DB_PORT (or DB_INSTANCE), DB_DATABASE, DB_USER and DB_PASSWORD. Quote password values in the env file if they contain spaces or #. Keep the file private. `DB_TRUST_SERVER_CERTIFICATE=true` is only for local development with a self-signed certificate; use a trusted certificate and false outside the lab.

PowerShell, from the extracted `Shopee_O1` folder:

```powershell
Copy-Item TV3_Purchasing_Nhan/backend/.env.example TV3_Purchasing_Nhan/backend/.env
notepad TV3_Purchasing_Nhan/backend/.env
npm install
```

`npm install` requires access to the npm registry and creates a workspace lockfile. Commit the generated lockfile after a successful install for team reproducibility. Node 22+ is required. Do not commit `.env` or `node_modules`. The source archive does not contain installed dependencies or a prebuilt production bundle.

## 2. Run the app

Development mode (two terminals, both in the extracted `Shopee_O1` folder):

```powershell
# Terminal 1
npm run dev:api
# Terminal 2
npm run dev:web
```

Open http://127.0.0.1:5173. Backend: http://127.0.0.1:3001/api/health. The default Vite proxy assumes port 3001; if you change the backend port, also change the proxy target in `shared/frontend/vite.config.js`.

Single-server mode (after npm install):

```powershell
npm run build
npm start
```

Open http://127.0.0.1:3001. The Express server serves the Vite build and API on the same origin. Both dev servers bind to localhost only. Use this mode for a classroom demo after confirming build and database access.

## 3. Application walkthrough

- **Product variants (3.1 + 3.2):** select a shop, search by title/SKU/variant, filter category, listing status and price, sort by product name, price or available stock. Add/edit/delete directly from the list. The form keeps product assignment and reserved stock read-only during edit. SQL Server checks all actual constraints, and errors are displayed in the UI. On successful write, the list reloads using the applied filters; a new SKU may be hidden by an active filter.
- **Sales analytics (3.3):** select a shop and a UTC date range, enter minimum gross amount per payment-method group and run the report. Default dates match the O2 seed (October 1 to December 1, 2026, end excluded). The bar chart, table and totals are based on actual procedure results. Gross amount is not profit or net revenue; returns are not deducted.
- Shop selection is a demo scope control, not authentication. No full checkout, real payment gateway, buyer UI or production authorization is included. Other database functions and triggers are demonstrated using the preserved SQL scripts.

## 4. Tests

```powershell
npm test          # dependency-free validation and service tests
npm run test:api  # HTTP route test with injected database double (requires npm install)
npm run build     # actual Vite production build
```

For the live API test, create a separate seeded `ShopeeDB_O3_Test` using `shared/sql/10_graded_tests/00_build_o3_scratch.sql` (SQLCMD Mode), map the app login with `TV3_Purchasing_Nhan/sql/11_application/02_map_app_login_scratch.sql`, set DB_DATABASE=ShopeeDB_O3_Test in TV3_Purchasing_Nhan/backend/.env, restart the backend, then run `npm run test:live`. The test refuses to write to the main database and cleans up its temporary SKU. Identity counters may advance. Use only a dedicated test database. Restore DB_DATABASE=ShopeeDB afterward and restart the backend. Follow `TV3_Purchasing_Nhan/docs/O4_DEMO_AND_ACCEPTANCE.md` for browser and SQL verification. No runtime test is claimed to have passed unless explicitly listed in O4_VALIDATION.md.

## 5. Troubleshooting

| Symptom | Check |
|---|---|
| Missing env variable | Copy .env.example, fill credentials, run from the workspace commands above. |
| ECONNREFUSED / ETIMEOUT | SQL Server service, TCP/IP, selected port or instance, local firewall. |
| ELOGIN | SQL authentication mode, login, password and user mapping. |
| Certificate error | Local self-signed certificate setting or trusted server certificate. |
| API 500 | Backend console reports a safe error code; verify O3 objects, role grants and database name in SSMS. |
| Empty sales | Choose a seeded active shop and historical dates; lower HAVING threshold. |
| Duplicate SKU / cannot delete | Expected SQL business error; read the message and choose valid values. |
| No package install | Check internet/proxy and Node version; no offline dependencies are bundled. |

Use `TV3_Purchasing_Nhan/docs/O4_API_CONTRACT.md` for endpoint details and `TV3_Purchasing_Nhan/docs/O4_VALIDATION.md` for limitations and actual offline test results.
