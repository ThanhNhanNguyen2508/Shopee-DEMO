# Manual acceptance and evidence capture

Run on the unique O5 App scratch database from your successful full run, using the existing O4 login mapping, or another fresh disposable scratch DB. Never rehearse destructive tests on the main database. The automated runner stops its own temporary server; to rehearse manually, explicitly configure an isolated scratch database in a separate terminal environment, and run the existing O4 build/start commands. Confirm `/api/health` returns the exact scratch database name before any write. Restore your original configuration after testing. Record actual results in the sign-off table; do not fill PASS in advance.

| ID | Action | Expected observation | Actual / evidence |
|---|---|---|---|
| M01 | Open UI on desktop; inspect Network tab | Health identifies scratch DB; shop/category lookups and variant procedure return live data | Pending |
| M02 | Add new SKU to Cotton T-Shirt; use invalid price/blank SKU, then valid price 123000 and stock 12 | Specific local validation; successful POST 201; refresh shows new SKU | Pending |
| M03 | Add duplicate; edit own new SKU to 135000/15; try editing reserved stock below current value | SQL_50120 for duplicate; successful PATCH; stock violation rejected, no change | Pending |
| M04 | Attempt delete order-linked DEMO-P01-A, then delete only the new SKU | SQL_50307 for historical SKU; successful DELETE for new SKU; historical row retained | Pending |
| M05 | Search Cotton, apply actual category, ACTIVE status, price bounds; sort price up/down, stock, reset; search impossible keyword | Network query contains selected parameters; result and ordering match SQL; clear empty state | Pending |
| M06 | Sales: Demo Cotton Studio, 2026-10-01 to 2026-12-01, min 0 then 200000 then very high | 575000 total, then 380000, then empty; chart/table agree | Pending |
| M07 | Reverse dates and price bounds | Clear validation, no invalid query | Pending |
| M08 | In a separate test-only process, point backend at an unused localhost port instead of real DB; open UI; restore correct configuration | API error / disconnected; no fabricated rows; reconnect after restoring config. Do not stop shared SQL Server. | Pending |
| M09 | Check keyboard navigation, modal cancel/Escape, readable mobile layout at 390px, and visible errors | Controls accessible, focus and cancel work; no clipped essential controls (record issues) | Pending |
| M10 | Re-run exact baseline verifier / fingerprint after cleaning only temporary SKU | All 253 row contents unchanged; no test SKU left | Pending |
| M11 | Demonstrate SQL functions/triggers in SSMS from O3 demo guide; explain why each is needed | Real output; team can explain DML effects and business rule | Pending |

## Sign-off

- Run ID / SQL Server version / Node version / browser version: __________________
- Automated summary path: __________________
- Manual evidence folder (screenshots, logs, notes): __________________
- Open defects / resolution / retest: __________________
- TV1, TV2, TV3, TV4, TV5 individual review and actual contributions: __________________
- Final decision: Pending / Accepted / Rejected. Date and reviewer: __________________

Every member must genuinely contribute SQL and understand the group's work, per Assignment 2 General Note. Planned owners are not proof of individual contribution. O6 should report measured results, not predicted output or unexecuted tests as PASS.
