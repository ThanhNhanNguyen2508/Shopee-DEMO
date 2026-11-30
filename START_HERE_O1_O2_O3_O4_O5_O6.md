# Shopee Marketplace Database — Assignment 2 final package

CO2014 Database Systems Lab | O1–O6 | SQL Server 2019/2022

This is the cumulative deliverable. The 131 files from the accepted O1–O5 archive are preserved byte-for-byte. O6 adds documentation, slides, demo instructions, reference documents and submission/acceptance records. It does not modify SQL, seed data, application code, permissions or test logic.

## Start here

- For the report, open `TV5_AfterSales_Kien/docs/O6/Assignment2_Final_Report.pdf` (editable DOCX also included).
- For presentation, open `TV5_AfterSales_Kien/docs/O6/Assignment2_Presentation.pptx` (speaker notes included; PDF also included).
- For setup and the live walkthrough, read `TV5_AfterSales_Kien/docs/O6/README.md` and `TV5_AfterSales_Kien/docs/O6/Demo_Guide.md`.
- For test evidence and team verification, read `TV5_AfterSales_Kien/docs/O6/Test_Report.md`, `Contribution_Log.md`, and `Submission_Checklist.md` in the same folder.

## Run the existing product

If O1–O5 are already installed and verified, keep the existing database and environment configuration. Do not rebuild or seed an existing database. For a fresh environment, use `shared/sql/build_o1_o2_o3.sql` in SQLCMD Mode and configure the dedicated application login as described in `START_HERE_O1_O2_O3_O4.md`.

From this directory, after configuring `TV3_Purchasing_Nhan/backend/.env` privately and installing Node.js 22+:

```powershell
npm install
npm run build
npm start
```

Open http://127.0.0.1:3001. Check `/api/health` before the demonstration. See the original O4 guide for developer mode and troubleshooting. For isolated tests, see `START_HERE_O1_O2_O3_O4_O5.md`.

## Evidence status

The requester confirmed acceptance of O1–O5. The supplied O5 archive includes actual offline logs for 18 unit tests and static checks, but not a full-run SQL Server/browser result or screenshots. O6 preserves this distinction. Add the actual local run's summary, logs, and verified screenshots before making runtime PASS claims. Each student should record their actual contribution; planned ownership is not proof of authorship. Follow the instructor's submission rules and applicable course policy on AI assistance.
