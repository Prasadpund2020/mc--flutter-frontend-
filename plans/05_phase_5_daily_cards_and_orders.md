# Phase 5: Daily Jar Entries, Monthly/Yearly Cards & Orders

> **Goal:** Deliver the core operational loop matching both the Proposed UI (Screen 3: Daily Entries) and the legacy APK (`card.html`, `monthly_card.html`, `yearly_card.html`, `myorders.html`, `past_order.html`), backed by `/api/v1/cards/*` and `/api/v1/orders/*` on `d:\prasad\monthlycards_node_backend`.

---

## 1. Backend API Support vs Legacy APK Field Parity

### 1.1 Daily Card Entries (`/api/v1/cards/*` vs `card.html` & `#addNewEntery`)

| Legacy APK Field (`card.html` / `popup.js`) | Node.js Backend Support (`card.validator.js` / `card.service.js`) | Proposed UI / Flutter Phase 5 Implementation |
| :--- | :--- | :--- |
| Route Filter (`select_route`) | `GET /routes/:id` returns assigned `customerIds` + `routeCustomers` | Optional Route filter chip/dropdown in Daily Entries overview & quick filter |
| `Regular Customer \| Event Organizer` tabs | Customers carry `eventCustomer` (`no` \| `yes`) | Segmented filter pill in Daily Register overview (`All \| Regular \| Event`) |
| `Customer` selector (`customer_id`) | `customerId` (required on `POST /cards` & `GET /cards/preview`) | Pill dropdown `McDropdownField<CustomerItem>` + QR Scan button at top of Daily Entries (matches Proposed UI Image 1) |
| `Date` (`date`) | `date` (`YYYY-MM-DD`, defaults to today) | `McDateField` defaulting to today |
| `Product` (`product_id`) | `productId` (`vendorProductId` or customer assigned product) | `McDropdownField<CustomerProductAssignment>` loaded from `/customers/:id/products` |
| `Sold` (`purchase_can` + `+/-`) | `purchaseCan` (number `>= 0`), stock-checked if `checkStock === 'yes'` | Numeric pill field + `-` / `+` stepper buttons + live stock chip when `checkStock` is enabled |
| `Empty` (`empty_can` + `+/-`, hidden if non-returnable) | `emptyCan` (integer `>= 0`), respects `returnable === 'yes'` | Numeric pill field + `-` / `+` stepper buttons; automatically hidden for non-returnable products |
| `Balance` (`balance_can`, read-only auto-calc) | `previousBottleBalance` returned by `GET /cards/preview`; auto-calculated & propagated by backend | Live preview box (`previousBalance + sold - empty`) matching Proposed UI `Balance` field, with optional override for vendor edit |
| `Pending Order Qty` banner | `pendingOrderQty` returned by `GET /cards/preview`; auto-completes matching pending order on create | Info badge on form when `pendingOrderQty > 0` |
| `Rate` (hidden/optional override) | `rate` optional override on `POST /cards` & `PATCH /cards/:id`; defaults to customer product rate | Shown as subtitle (`Rate: ₹X`) and editable in Edit Entry sheet |
| `Share on WhatsApp` checkbox | Handled natively on client (`LauncherService.openWhatsApp`) | Checked checkbox pill (`Share on WhatsApp`) with green WhatsApp icon (matches Proposed UI Image 1) |
| `Submit` / `Update` & `Cancel` buttons | `POST /api/v1/cards` (create), `PATCH /api/v1/cards/:id` (edit, vendor only), `DELETE /api/v1/cards/:id` (delete, vendor only) | Primary gradient pill button (`Submit` / `Update`) + outlined `Cancel` button (matches Proposed UI Image 1) |
| Bottom dark summary bar (`Daily Total: Sold \| Empty \| Balance`) | `GET /api/v1/cards?date=YYYY-MM-DD` returns `summary: { totalPurchaseCan, totalEmptyCan, totalAmount }` | Dark-navy `McFabSummaryBar` pinned above bottom nav (`Total` sold jars / amount, `Balance` / empty summary, `+` quick reset/add button) |

> [!NOTE]
> The legacy `#addNewEntery` modal also contains `Submit & Add Payment` and `Pending Amount` display. Payment collection endpoints (`/api/v1/payments`) belong to Phase 6; in Phase 5, we preserve customer pending balance info via `customer.summary` and will link `Submit & Add Payment` to Phase 6's `CollectPaymentScreen`.

---

### 1.2 Monthly & Yearly Cards (`/api/v1/cards/customer/:customerId/monthly` & `/summary` vs `monthly_card.html` & `yearly_card.html`)

| Legacy APK (`monthly_card.html` / `yearly_card.html`) | Node.js Backend (`card.service.js`) | Phase 5 Implementation |
| :--- | :--- | :--- |
| Top Product tabs (`10 Ltr`, `20 Ltr Jar`, etc.) | `productId` filter on `/monthly` & `/summary`; returns `product: { id, name, unit, returnable, columns }` | Horizontal product selector chips using customer's assigned products |
| Month & Year navigation (`<` Month YYYY `>`) | `year` & `month` (`1..12`) query params; `period: { year, month }` | Month/Year bar with `<` and `>` arrows + quick year picker |
| `Monthly \| Yearly` toggle | `GET /cards/customer/:id/summary?period=monthly\|yearly&year=YYYY` | Segmented toggle (`Daily Register \| Monthly Totals \| Yearly Totals`) |
| Daily grid (`Date`, `Sold`, `Empty`, `Balance`, `Delivered By`, `Edit`/`Delete`) | `items[]` with `cardId, date, time, purchaseCan, emptyCan, balanceCan, rate, amount, deliveredBy, canEdit` | Modern day-by-day cards/table rows with `Delivered By` chip and vendor `Edit`/`Delete` actions (`canEdit`) |
| Bottom summary toast (`Sold`, `Empty`, `Amount`, `Latest Balance`) | `totals: { sold, empty, amount, latestBalance }` | Pinned dark-navy `McFabSummaryBar` showing Total Sold & Amount/Balance |

---

### 1.3 Orders (`/api/v1/orders/*` vs `myorders.html` & `past_order.html`)

| Legacy APK (`myorders.html` / `past_order.html`) | Node.js Backend (`order.validator.js` / `order.service.js`) | Phase 5 Implementation |
| :--- | :--- | :--- |
| Filter tabs (`All Order`, `Today's Order`, `Upcoming Order's`) & `Past Order's` screen | `GET /api/v1/orders?mode=upcoming\|past\|all&status=pending\|completed\|delete&fromDate=&toDate=` | Top `McSegmentedTabs` (`Upcoming \| Past \| All`) + status filter chips & search box |
| Add/Edit Order modal (`Customer`, `Product`, `Date`, `Jar Qty`, `Delivery Time`, `Order Type`, `Address`) | `POST /orders` (`customerId?`, `productId`, `date`, `qty`, `address`, `deliveryTime`, `orderType`); `PATCH /orders/:id` (`action: 'edit' \| 'postpone'`) | Bottom sheet `OrderFormSheet` supporting Add, Edit, and Postpone (`newDate`), auto-prefilling customer address |
| Order Card & Detail modal (`Added By`, `Product`, `Name`, `Contact`, `Date`, `Delivery Time`, `Jar Qty`) | `formatOrderRow` returns `id, customerId, customerName, customerContact, productName, date, qty, status, placedBy, placedByName, address, deliveryTime, orderType, permissions` | `OrderCard` + `OrderDetailSheet` with `permissions`-gated actions (`canComplete`, `canPostpone`, `canEdit`, `canCancel`, `canRemind`) |
| `Complete` (`#complete_order`) | `POST /orders/:id/complete` (vendor & driver) | Green confirm dialog -> completes order & invalidates list |
| `Cancel` (`#delete_order`) | `DELETE /orders/:id` (soft status `'delete'`, or `?hardDelete=true` for vendor) | Danger confirm dialog -> cancels/removes order |
| Customer `Remind` (2h cooldown) | `POST /orders/:id/remind` (customer only, today's pending orders, 2h rate limit) | Shown for Customer role when `permissions.canRemind` is true |

---

## 2. File Implementation Checklist

### Endpoints & Routing
- [x] Add `cardById`, `orderById`, `completeOrder`, `remindOrder` to `lib/core/network/api_endpoints.dart`
- [x] Add routes `customerCardsPath` (`/customers/cards`) and `ordersPath` (`/orders`) in `lib/app/router/route_names.dart`
- [x] Wire Bottom Tab 2 (`DailyEntriesScreen`), Customer Detail "View Cards" -> `CustomerMonthlyCardScreen`, and Drawer `Orders` (`Upcoming Order's` / `Past Order's`) in `lib/app/router/app_router.dart`

### Data Layer & State (`lib/features/cards/` & `lib/features/orders/`)
- [x] `lib/features/cards/data/models/card_models.dart`: `CardEntryItem`, `DailyCardsResponse`, `CardEntryPreview`, `MonthlyCardResponse`, `CardPeriodSummaryResponse`
- [x] `lib/features/cards/data/repositories/card_repository.dart`: `listDailyCards`, `getPreview`, `getMonthlyCard`, `getCardSummary`, `createCard`, `updateCard`, `deleteCard`
- [x] `lib/features/cards/providers/card_providers.dart`: `dailyCardsProvider`, `cardPreviewProvider`, `customerMonthlyCardProvider`, `customerCardSummaryProvider`, `CardController`
- [x] `lib/features/orders/data/models/order_models.dart`: `OrderPermissions`, `OrderItem`, `OrdersListResponse`
- [x] `lib/features/orders/data/repositories/order_repository.dart`: `listOrders`, `getOrder`, `createOrder`, `updateOrder`, `completeOrder`, `remindOrder`, `cancelOrDeleteOrder`
- [x] `lib/features/orders/providers/order_providers.dart`: `OrderFilter`, `ordersListProvider`, `OrderController`

### Presentation Screens
- [x] `lib/features/cards/presentation/daily_entries_screen.dart` (Bottom Tab 2 — Proposed UI Image 1 entry card + today's register + QR customer pick + WhatsApp share + `McFabSummaryBar`)
- [x] `lib/features/cards/presentation/customer_monthly_card_screen.dart` (Customer Monthly/Yearly jar ledger with product filter, `< Month Year >`, Daily / Monthly / Yearly views, vendor Edit/Delete)
- [x] `lib/features/orders/presentation/orders_screen.dart` (Upcoming / Past / All tabs, create/edit/postpone sheet, complete/cancel/remind actions, detail bottom sheet)

### Verification
- [x] Unit & repository tests: `test/features/cards/phase5_models_and_repos_test.dart`
- [x] Widget tests: `test/features/cards/phase5_screens_test.dart`
- [x] Run `flutter analyze` (0 issues) and `flutter test` (100% pass)
