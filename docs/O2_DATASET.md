# O2 — Sample dataset specification

Source: Assignment 1 report (Sections 3, 4, 6), Assignment 2 rubric (1.2), and English Implementation & Work Allocation plan (page 14). The following are designed synthetic fixtures, not live Shopee records. Counts follow the plan exactly.

| Module | Rows | Total |
|---|---|---:|
| TV1 — Accounts | Account: 12, BuyerProfile: 7, SellerProfile: 6, Address: 12 | 37 |
| TV2 — Catalogue | Shop: 6, Category: 8, Product: 12, ProductVariant: 20, ProductImage: 18 | 64 |
| TV3 — Purchasing | Cart: 7, CartItem: 12, SalesOrder: 12, OrderItem: 22 | 53 |
| TV4 — Payment & Delivery | PaymentAttempt: 16, Carrier: 5, ShopCarrier: 10, Shipment: 7, ShipmentEvent: 35 | 73 |
| TV5 — After Sales | ShopVoucher: 6, Review: 8, ReturnRequest: 5, ReturnItem: 7 | 26 |
| Total | 22 tables | 253 |

## Seed order and ownership

Accounts / buyer-cart bundles → catalogue / product-image-variant bundles → carrier configuration and vouchers → cart items and checkout → payment and shipment events / lifecycle → reviews and returns. Cart creation is owned by the account creation operation while Cart remains TV3's relation; voucher creation is before checkout while ShopVoucher remains TV5's relation. Six fragments compose one batch so output IDs remain available. The only direct table writes are the additional variants and current-price update, under the O1 lock, with constraints and triggers enabled.

## Orders: expected monetary values (VND)

| Stable group code | Final status | Mode | Subtotal | Shipping | Discount | Payable |
|---|---|---|---:|---:|---:|---:|
| DEMO-CHECKOUT-01-S1 | DELIVERED | PREPAID_ONLINE | 385,000 | 15,000 | 20,000 | 380,000 |
| DEMO-CHECKOUT-01-S2 | DELIVERED | COD | 500,000 | 22,000 | 35,000 | 487,000 |
| DEMO-ORDER-03 | DELIVERED | PREPAID_ONLINE | 295,000 | 18,000 | 15,000 | 298,000 |
| DEMO-ORDER-04 | DELIVERED | PREPAID_ONLINE | 310,000 | 20,000 | 10,000 | 320,000 |
| DEMO-ORDER-05 | DELIVERED | COD | 335,000 | 22,000 | 25,000 | 332,000 |
| DEMO-ORDER-06 | DELIVERED | PREPAID_ONLINE | 200,000 | 15,000 | 20,000 | 195,000 |
| DEMO-ORDER-07 | SHIPPED | COD | 730,000 | 20,000 | 35,000 | 715,000 |
| DEMO-ORDER-08 | CREATED | PREPAID_ONLINE | 365,000 | 22,000 | 15,000 | 372,000 |
| DEMO-ORDER-09 | CONFIRMED | PREPAID_ONLINE | 155,000 | 18,000 | 7,750 | 165,250 |
| DEMO-ORDER-10 | PROCESSING | COD | 310,000 | 20,000 | 25,000 | 305,000 |
| DEMO-ORDER-11 | CANCELLED | PREPAID_ONLINE | 185,000 | 22,000 | 20,000 | 187,000 |
| DEMO-ORDER-12 | EXPIRED | PREPAID_ONLINE | 90,000 | 18,000 | 0 | 108,000 |

All payment attempts equal their order's full historical payable amount. Six DELIVERED orders have one SUCCESS attempt each; one additional CONFIRMED online order is paid but not yet shipped, and is excluded from delivered-only sales reports.

## Demo fixture catalog

| Requirement / rule | Fixture / expected outcome |
|---|---|
| R01 / profiles | demo_khanh: active account, suspended buying profile; demo_quynh: suspended account; demo_hoa and demo_khanh are both buyer and seller; demo_admin has neither profile. |
| R02 / R06 | DEMO-CHECKOUT-01-S1: original street `1 Demo Street` and price 100,000; saved address now `99 Demo New Street`, product renamed and current SKU price 115,000. |
| R03 / R15 | Two roots and six leaf categories; each product is assigned to a leaf. |
| R04 | CREATED, CONFIRMED, PROCESSING each hold reservations. CANCELLED and EXPIRED release; SHIPPED/DELIVERED consume physical stock. DEMO-P04-B has zero stock. See expected manifest for every SKU. |
| R05 | DEMO-CHECKOUT-01-S1 and S2 represent one buyer's cart split across two shops; each order has same-shop lines. |
| R07 / R14 | All five payment methods, success/failure/expiry/pending; retry on S1, order 03, order 04 and order 08; COD success after delivery; order 07 is COD pending. |
| R08 / Task 2.2.2 | DEMO-TRACK-07 ends at DELIVERY_FAILED, with four previous events. Use a disposable copy for UPDATE/DELETE of the last non-milestone event. |
| R09 | Eight eligible reviews; Cotton T-Shirt average 4.0000 (ratings 5 and 3); unrated products return NULL. |
| R10 / R12 / Task 2.2.1 | DEMO-CHECKOUT-01-S1 line 1: purchased 3, approved 1 then 2 across two requests; remaining quantity 0. Any further approval must fail. Five requests, seven lines; all four request states represented. |
| R11 | Five vouchers valid at historical snapshot, one expired; fixed and percentage discounts; cancellation releases use. Final usage: 2 per valid voucher, 0 for expired. |
| R13 | Four active carriers and one inactive; one disabled shop-carrier link; carrier 4 does not support COD. Five active shops have valid carrier configurations. |
| R16 | Twelve saved addresses, including multiple addresses for buyers and at most one default per owner. |
| R17 / Task 2.4.1 | DEMO-ORDER-06: 2 × 100,000 + 15,000 − 20,000 = 195,000, despite current catalog price of 115,000. |
| Task 2.1 CRUD | DEMO-P03-B is an unused SKU with another variant in the same product. DEMO-P01-A has order history; DEMO-P01-B is unreferenced; DEMO-P01-A has a second variant. DEMO-P06-A is the only variant of its product. DEMO-P02-B has a cart reference. |
| Task 2.3 search | Five active shops, one setup shop, ACTIVE/DRAFT/INACTIVE listings, varied categories, prices and stock. Keyword `Cotton`, shop `Demo Cotton Studio`, and sort Price provide useful results. |
| Task 2.3 analytics | `Demo Cotton Studio`, date window [2026-10-01, 2026-12-01): SHOPEEPAY 380,000 and CARD 195,000, one delivered paid order each; HAVING minimum 200,000 leaves SHOPEEPAY only. |

## Decisions and boundaries

The plan gives counts and scenarios, not individual values. Names, prices, dates, quantities, statuses and refund amounts are chosen for coherent demo coverage. Refund amounts are approved demo summaries, not a new refund policy. No O1 SQL objects were altered. Invalid data is not stored in O2; use the existing O1 smoke tests and future O3 negative tests for rejection scenarios. Dates are fixed and interpreted in UTC except ShipByDate (local calendar). The fixture uses an administrator-only setup path; future graded O3 CRUD routines must use the existing controlled write protocol. O2 includes no external service integrations.

`O2_expected_manifest.json` is an offline expected-results reference, not an SQL Server export or evidence of a successful execution. SQL verification is provided separately. Run on the actual SQL Server instance to confirm the baseline.
