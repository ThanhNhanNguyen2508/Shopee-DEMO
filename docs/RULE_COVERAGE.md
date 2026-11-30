# Rule coverage and handoff matrix

All rules are implemented for supported writes (procedures and restricted roles). A constraint evaluated at placement, such as voucher eligibility or carrier availability, is not re-evaluated against a later configuration change. The current-state audit checks persistent invariants; scratch tests exercise operation-time checks. Runtime acceptance is pending.

| Rule | Implementation | Acceptance case / owner |
|---|---|---|
| R01 Buying permission | `usp_PlaceOrder` checks active Account, BuyerProfile, Shop, Product; lock protects status reads | Suspended buyer rejects; prior orders retained — TV3 + TV1 |
| R02 Address ownership/snapshots | `usp_PlaceOrder` validates saved address owner or direct input; copies 5 fields; `trg_OrderSnapshotsGuard` freezes order | Other owner's address rejects; edit/delete address leaves order intact — TV3 + TV1 |
| R03 Category cycles | Self-FK + CHECK; `trg_CategoryIntegrity` walks ancestor path and detects multi-row cycles | Reject reparenting root under child — TV2 |
| R04 Stock | CHECK stock; `usp_PlaceOrder` reserves; `usp_TransitionOrder` fulfils/releases once; cart does not reserve; stock values on read | Reject shortage, release on cancel/expiry; race tests pending — TV3 |
| R05 Order shop | `trg_OrderItemIntegrity` checks variant→product→shop; immutable Product.ShopID, Variant.ProductID, order shop | Reject other-shop SKU — TV3 + TV2 |
| R06 Historical purchases | Placement copies title/label/price; immutable order snapshots and order-line update/delete guards; permission boundary prevents later line insertion | Catalogue changes don't affect snapshots — TV3 |
| R07 Payment timing/mode | `trg_PaymentIntegrity` and `trg_ShipmentEvent_Reconcile`; payment status procedure requires COD cash confirmation; prepaid success before collection | Reject prepaid pickup before success and premature COD success — TV4 + TV3 |
| R08 Chronology | Shipment row CHECK; event reconciliation trigger checks ordered event time, derives milestones/cache, protects confirmed events; append calls order transition atomically | Insert/update/delete ordinary event; reject decreasing time — TV4 |
| R09 Review eligibility | `trg_ReviewEligibility` compares buyer, purchased product, delivery time; UQ(OrderID,ProductID); rating CHECK | Reject other buyer, absent product, pre-delivery review — TV5 |
| R10 Approved returns | `trg_ReturnItem_Validate` checks affected order lines set-wise; CHECK 0<=ApprovedQty<=RequestedQty; approval transaction lock | Approve 1+2 of 3, reject next 1 and multi-row overflow — TV5 |
| R11 Voucher | `usp_ValidateVoucherForOrder` checks shop, half-open interval, min spend, cap, rounded discount, counted statuses; `usp_SaveVoucher` prevents usage limit below existing use | Reject expired/exhausted; cancel/expiry releases; no change from return — TV5 + TV3 |
| R12 Return ownership | `usp_CreateReturnRequest` checks buyer and creates lines; `trg_ReturnItem_Validate` compares order IDs; request order immutable; approve checks shop | Reject wrong buyer and cross-order line — TV5 |
| R13 Carrier | `usp_SetShopStatus`, `usp_SetCarrierConfig`, `usp_PlaceOrder`, `usp_CreateShipment`; active shop must have active enabled carrier; COD requires carrier support | Reject last carrier disable and unsupported COD assignment — TV4 + TV2 |
| R14 Full successful payment | Filtered unique SUCCESS index; payment trigger checks total/mode, retains attempts, blocks new attempts on paid/closed orders; payment procedure controls status | Reject partial amount/new paid attempt; duplicate success index — TV4 |
| R15 Leaf category | Product trigger rejects non-leaf assignment; Category trigger rejects new child under a used category | Reject both paths — TV2 |
| R16 Address limits | Filtered unique default index; `trg_AddressLimit` counts per account; `usp_SaveAddress` switches default atomically | Reject eleventh/second default — TV1 |
| R17 Financial consistency | `v_OrderLineAmounts`, `v_OrderFinancials`; checkout calculates subtotal and discount; CHECK for nonnegative fees/no-voucher discount; payment trigger compares total | Exact historical payable; reject empty lines/negative shipping — TV3 + TV4 |

## Other Assignment 1 structural and business requirements

- Account specialization is partial and overlapping, with inherited PK/FK; optional Email unique among non-null values. One shop per seller; one cart per buyer created together. No physical deletion of historical orders/lines/payments. FK default NO ACTION protects referenced records.
- Category self-FK, product leaf validation, SKU unique within shop via trigger, at least one variant via bundle and delete trigger, 1–9 images/exactly one cover via bundle/replace routine and index/limit trigger.
- One order per shop/delivery group (caller supplies one group at a time; split a multi-shop cart into multiple calls). Unique cart item pair; quantity update on repeat selection. No AddressID stored in SalesOrder.
- One outbound Shipment per order and globally unique TrackingNo. Payment retry history; one full successful payment. Optional ShipmentEvent Location and Note.
- Voucher scoped uniqueness and dates; review once per purchased order/product; ReturnItem composite FK to original OrderItem and composite PK. Return request created with lines, never physically deleted via supported operations. All quantities and monetary CHECK constraints are in DDL where possible.

## O3 contracts to preserve

`usp_InsertProductVariant`, `usp_UpdateProductVariant`, `usp_DeleteProductVariant`, `usp_SearchProductVariants`, `usp_GetShopSalesReport`, `fn_CalculateOrderAmount`, `fn_ReturnableQuantity` remain unimplemented graded deliverables. Use exact signatures in the Assignment 2 Word plan. `trg_ReturnItem_Validate` and `trg_ShipmentEvent_Reconcile` already exist in O1; do not duplicate. The latter calculates only planned CurrentStatus plus existing milestone timestamps. The other six derived attributes use the five views, with null rating for products/shops without reviews.
