// Regenerates 01_apply_tv3_upgrade.sql from the TV3 module fragments (single source of truth).
// Usage (from the repository root): node TV3_Purchasing_Nhan/sql/12_upgrade/build_upgrade.mjs [--check]
import {readFileSync, writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';

const sqlDir = new URL('../', import.meta.url);
export const SOURCES = ['03_triggers/03_purchasing.sql', '04_procedures/04_purchasing.sql', '11_application/03_grant_order_overview.sql'];
export const OUTPUT = fileURLToPath(new URL('01_apply_tv3_upgrade.sql', import.meta.url));

const HEADER = `-- GENERATED FILE - do not edit. Source: TV3_Purchasing_Nhan/sql/{03_triggers,04_procedures,11_application/03_*}.
-- Regenerate: node TV3_Purchasing_Nhan/sql/12_upgrade/build_upgrade.mjs
-- Applies the current TV3 trigger/procedure definitions to an EXISTING ShopeeDB / scratch database built from
-- shared/sql/build_*.sql. Idempotent (CREATE OR ALTER keeps object IDs and existing GRANTs). No data is changed.
-- Run: sqlcmd -S <server> -E -b -d <ShopeeDB | ShopeeDB_O3_Test> -i TV3_Purchasing_Nhan/sql/12_upgrade/01_apply_tv3_upgrade.sql
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
GO
IF OBJECT_ID(N'dbo.SalesOrder', N'U') IS NULL OR OBJECT_ID(N'dbo.usp_ValidateVoucherForOrder', N'P') IS NULL OR OBJECT_ID(N'dbo.usp_AcquireWriteLock', N'P') IS NULL
    THROW 50400, 'Run this upgrade inside a database built with shared/sql/build_all.sql or build_o1_o2_o3.sql (or a scratch build).', 1;
GO
`;

export function render() {
  const parts = SOURCES.map(rel => {
    const text = readFileSync(new URL(rel, sqlDir), 'utf8').replace(/\r\n/g, '\n');
    return `-- ===== ${rel}\n` + text.replace(/^CREATE (PROCEDURE|TRIGGER) /gm, 'CREATE OR ALTER $1 ');
  });
  return HEADER + parts.join('\n') + `PRINT 'TV3 upgrade applied to ' + DB_NAME() + '.';\nGO\n`;
}

if (process.argv[1] && fileURLToPath(import.meta.url) === process.argv[1]) {
  const text = render();
  if (process.argv.includes('--check')) {
    const current = readFileSync(OUTPUT, 'utf8');
    if (current !== text) { console.error('01_apply_tv3_upgrade.sql is stale; regenerate it.'); process.exit(1); }
    console.log('01_apply_tv3_upgrade.sql is up to date.');
  } else { writeFileSync(OUTPUT, text); console.log('Wrote', OUTPUT); }
}
