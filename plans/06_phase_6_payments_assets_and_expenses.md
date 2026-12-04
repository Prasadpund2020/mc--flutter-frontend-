# Phase 6: Payments, UPI Links, Deposits, Dispensers & Expenses

> **Goal:** Deliver complete Customer Payment Ledgers, UPI Payment Link Generation & WhatsApp/QR Collection, Customer Payment History (with monthly opening/closing balances & vendor edit/delete), Deposits & Dispensers Asset Tracking, and Vendor Expenses with type/employee autocomplete — backed by `/api/v1/payments/*`, `/api/v1/deposits/*`, `/api/v1/dispensers/*`, and `/api/v1/expenses/*`.

---

## 1. Backend API Support vs Legacy APK Parity

### 1.1 Payments & UPI Flow (`/api/v1/payments/*` vs `payment.html`, `history.html`, `update_payment.html`)

| Legacy APK (`payment.html` / `history.html` / `popup.js`) | Node.js Backend (`payment.validator.js` / `payment.service.js`) | Flutter Phase 6 Implementation |
| :--- | :--- | :--- |
| Payment List (`Total Due`, `Last Order`, `Last Pay.`, search, min-due filter, sort) | `GET /api/v1/payments/summary` (`status`: `all\|due\|advance\|settled`, `search`, `customerId`) + `totals` + `upiId` | `PaymentsScreen`: Segmented status tabs (`All \| Due \| Advance`), search box, min-due / sort chips, customer ledger cards, bottom dark-navy `McFabSummaryBar` (`Total Due`, `Total Adv.`, `+`) |
| `Add Payment` modal (`Customer`, `Amount`, `Date`, `Payment Mode`: `Cash \| Online \| Cheque`, `Note/Comment`, `Collect`, WhatsApp receipt) | `POST /api/v1/payments` (`customerId`, `amount`, `date`, `time`, `paymentMode`, `paymentText`, `collect`); Pro plan gate for backdated `date < today` (`previous_payment`) | `CollectPaymentSheet`: Pre-fills customer pending balance, mode chips (`Cash`, `Online`, `Cheque`, `UPI`), `McDateField`, note, `☑ Share Receipt on WhatsApp` |
| `Request Payment` & UPI ID (`#sendmessagepopup` + `add_upid`) | `PUT /api/v1/payments/upi-id`, `POST /api/v1/payments/links`, `POST /api/v1/payments/customer/:customerId/remind`, `GET /api/v1/payments/links/:code` | `RequestUpiPaymentSheet`: Configure/edit Vendor `upiId` (`handle@bank`), auto-fill due `amount` & note, generates `upi://pay?cu=INR&pa=...&pn=...&tn=...&am=...`, renders **UPI QR Code** (`QrImageView`), opens native UPI app via `url_launcher`, or shares payment reminder + `upiUri` via WhatsApp! |
| `History` & `Edit Payment` (`history.html`, `update_payment.html`) | `GET /api/v1/payments/customer/:customerId` (monthly `openingBalance`, `monthPurchase`, `monthPaid`, `closingBalance`, `overallSummary`, `items` with `canEdit`/`canDelete`); `PATCH /payments/:id`; `DELETE /payments/:id` | `CustomerPaymentHistoryScreen`: Monthly ledger card (`< Month YYYY >`), overall summary KPIs, itemized list with vendor Edit/Delete + Add Payment & Pay via UPI actions |
| CSV Export (`Export`) | `GET /api/v1/payments/export` (Pro feature `download_report`) | Share/Save CSV via `SharePlus` when authorized |

---

### 1.2 Deposits & Dispensers (`/api/v1/deposits/*`, `/api/v1/dispensers/*` vs `deposit.html`, `dispenser.html`)

| Legacy APK (`deposit.html` / `dispenser.html`) | Node.js Backend (`asset.service.js`) | Flutter Phase 6 Implementation |
| :--- | :--- | :--- |
| Customer Deposit List (`Name`, `Prod. Name`, `Amount`, `Added By/Driver`, `Edit`) & Return Deposit | `GET /api/v1/deposits` (`items` with `customerId, customerName, customerContact, productName, driverName, deposit`, `summary.totalDeposit`), `PATCH /deposits/:id`, `POST /deposits/:id/return` | `AssetsTrackingScreen(initialTab: 0)` (`Deposits` tab): Searchable cards showing deposit ₹, product & driver, Vendor `Edit Deposit` & `Mark Returned (₹0)` actions, `McFabSummaryBar` showing total deposit ₹ |
| Customer Dispenser List (`Name`, `Prod. Name`, `No. of Disp.`, `Added By/Driver`, `Edit`) & Collect | `GET /api/v1/dispensers` (`summary.totalDispensers`), `PATCH /dispensers/:id`, `POST /dispensers/:id/collect` | `AssetsTrackingScreen(initialTab: 1)` (`Dispensers` tab): Searchable cards showing dispenser count, Vendor `Update Count` & `Collect All (0)` actions, `McFabSummaryBar` showing total dispensers |

---

### 1.3 Vendor Expenses (`/api/v1/expenses/*` vs `expenses.html`)

| Legacy APK (`expenses.html`) | Node.js Backend (`expense.validator.js` / `expense.service.js`) | Flutter Phase 6 Implementation |
| :--- | :--- | :--- |
| Expense list (`Date`, `Type`, `Amount`, `Employee`, `Edit`, `Delete`), Search, Bottom total bar | `GET /api/v1/expenses` (`fromDate`, `toDate`, `type`, `employeeName`, `search`, `summary.totalAmount`), `POST /expenses`, `PATCH /expenses/:id`, `DELETE /expenses/:id` | `ExpensesScreen`: Search & Type filter, expense cards with Edit/Delete, `McFabSummaryBar` with `Total Expense` & `+ Add Expense` |
| Typeahead autocomplete (`Type`, `Employee Name`) | `GET /api/v1/expenses/suggestions` (`types[]`, `employeeNames[]`) | `Autocomplete` / quick-pick suggestion chips inside `ExpenseFormSheet` |

---

## 2. File Implementation Checklist

### Endpoints, Services & Routing
- [x] Add parameterized Payment, Deposit, Dispenser & Expense endpoints to `lib/core/network/api_endpoints.dart`
- [x] Add `launchUpiUri` helper in `lib/core/services/launcher_service.dart`
- [x] Add `payments`, `customerPaymentHistory`, `deposits`, `dispensers`, `expenses` routes in `lib/app/router/route_names.dart` and wire them in `lib/app/router/app_router.dart` (replacing Phase 6 `openModule` placeholders in Drawer & adding quick links from `CustomerDetailScreen` & `DailyEntriesScreen`)

### Data Layer & State (`lib/features/payments/`, `assets_tracking/`, `expenses/`)
- [x] `lib/features/payments/data/models/payment_models.dart`: `CustomerLedgerRow`, `PaymentSummaryTotals`, `PaymentSummaryResponse`, `PaymentEntryItem`, `MonthlyPaymentLedger`, `CustomerPaymentHistoryResponse`, `PaymentLinkResult`, `PaymentReminderResult`
- [x] `lib/features/payments/data/repositories/payment_repository.dart`: `getSummary`, `exportCsv`, `getCustomerHistory`, `remindCustomer`, `updateUpiId`, `createPaymentLink`, `getPaymentLinkByCode`, `createPayment`, `updatePayment`, `deletePayment`
- [x] `lib/features/payments/providers/payment_providers.dart`: `PaymentSummaryFilter`, `CustomerPaymentQuery`, `paymentSummaryProvider`, `customerPaymentHistoryProvider`, `PaymentController`
- [x] `lib/features/assets_tracking/data/models/asset_models.dart`, `repositories/asset_repository.dart`, `providers/asset_providers.dart`
- [x] `lib/features/expenses/data/models/expense_models.dart`, `repositories/expense_repository.dart`, `providers/expense_providers.dart`

### Presentation Screens
- [x] `lib/features/payments/presentation/payments_screen.dart` (Collect Payment & Customer Receivable Ledger + `CollectPaymentSheet` + `RequestUpiPaymentSheet` with live QR & WhatsApp/UPI intent)
- [x] `lib/features/payments/presentation/customer_payment_history_screen.dart` (Monthly Ledger + Itemized History + Edit/Delete)
- [x] `lib/features/assets_tracking/presentation/assets_tracking_screen.dart` (Tabbed `Deposits | Dispensers` tracker with update/return/collect actions)
- [x] `lib/features/expenses/presentation/expenses_screen.dart` (Vendor Expenses + type/employee suggestion chips + CRUD)

### Verification
- [x] Unit & repository tests: `test/features/payments/phase6_models_and_repos_test.dart`
- [x] Widget tests: `test/features/payments/phase6_screens_test.dart`
- [x] Run `flutter analyze` (0 issues) and `flutter test` (100% pass)
