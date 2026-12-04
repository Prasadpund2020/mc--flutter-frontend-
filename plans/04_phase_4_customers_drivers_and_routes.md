# Phase 4 — Customers, Contact Import, QR Codes, Drivers & Routes

> **Parent Plan:** [00_master_plan.md](file:///f:/FlutterProjects/m-card-flutter/plans/00_master_plan.md)  
> **Legacy UI References:** `d:\MonthlyCards\app\src\main\assets\` (`customer.html`, `inactive_user.html`, `driver.html`, `driver_payment.html`, `driver_payment_history.html`, `route.html`, `route_customer.html`) & `ScanActivity.java` / `MainActivity.java` (`openContact()`)  
> **Backend API References:** `d:\prasad\monthlycards_node_backend` (`/api/v1/customers/*`, `/api/v1/drivers/*`, `/api/v1/routes/*`, `/api/v1/qr/vendor/poster.pdf`)  
> **UI Direction:** Proposed UI Image 1 (`Customers` list with pastel monogram cards + `● Active` pills, and `Add Customer` form with centered avatar, `Normal | Event Organizer` radio, `+91` mobile + Contact Picker/WhatsApp badge, `City`, `Address`, `Email`, `Product`, `Rate`, `Balance Jar of Previous Date`, `Dispensers`, `Deposit`, `✓ Submit` / `Cancel`).

---

## 1. Scope & Exact Legacy Parity

### 1.1 Customers (`customer.html`, `inactive_user.html` -> `/customers/*`)
- **Customers List (Bottom Tab 1 — matches Proposed UI Image 1 Left):**
  - Curved blue header with Drawer menu, Search toggle (`search`), QR Scan shortcut (`mobile_scanner`), `+` Add Customer button, and overflow (`Inactive Customers`, `Download CSV`, `Vendor QR Poster`).
  - Segmented filter (`Regular` | `Event Organizer` | `Suspended`) + paginated list of `McCustomerCard` rows (pastel monogram initials, customer name, `+91 ...` phone or masked for drivers, `● Active` / `Inactive` badge, plus subtle bottle/due pill on tap).
  - Tap customer -> **Customer Detail & Actions Sheet/Screen** (Edit details, View/Assign Products `/customers/:id/products`, Customer QR Code `/customers/:id/qr`, Call / WhatsApp, Suspend / Activate / Remove).
- **Add / Edit Customer Screen (matches Proposed UI Image 1 Center):**
  - Top circular customer avatar placeholder + `Customer Type` radio (`Normal` vs `Event Organizer`).
  - `Mobile` (`McPhoneField` with `+91` + native **Contact Picker** button via `flutter_contacts` importing name & phone).
  - `Name`, `City` dropdown (from vendor's state cities or searchable picker), `Address`, `Email`.
  - When creating: `Select Product` dropdown, `Rate` (auto-filled from selected product, editable), `Balance Jar of Previous Date`, `Dispensers`, `Deposit`, optional `Assign to Route` dropdown, optional `Pending Due Amount`, `GST No.`.
  - Sticky bottom `✓ Submit` (`McPrimaryButton`) & `Cancel` (`McSecondaryButton`).
- **Inactive Customers (`inactive_user.html` -> `GET /customers/inactive`):**
  - Filter by inactive window (`10 / 20 / 30 / 60 days`), `Regular | Event Organizer` tabs, and quick Call / WhatsApp follow-up.
- **Customer QR & Scanner (`GET /customers/:id/qr`, `mobile_scanner`):**
  - Displays QR code (`name/customerId` payload matching `ScanActivity.java`) with share button + Vendor Printable QR Poster PDF link (`/qr/vendor/poster.pdf`).
  - Native camera QR scanner parses `name/customerId` and jumps directly to that customer or daily entry.

### 1.2 Drivers & Driver Payouts (`driver.html`, `driver_payment.html`, `driver_payment_history.html` -> `/drivers/*`)
- **Drivers List & CRUD (`GET/POST/PATCH /drivers`, `PATCH /drivers/:id/status`):**
  - Searchable driver cards with `uncollectedAmount` badge, Active/Suspended toggle, Add/Edit Driver modal (with Contact Picker), Call/WhatsApp driver, and temporary PIN display when auto-generated.
- **Driver Collections (`GET /drivers/:id/collections`, `POST /drivers/collections/mark-collected`):**
  - Shows pending cash/collections held by driver(s) with multi-select checkboxes and `Mark Collected` action.
- **Driver Payouts (`GET /drivers/payouts/summary`, `GET/POST/PATCH/DELETE /drivers/:id/payouts`):**
  - Summary of total paid per driver + Driver Payout History screen with Add/Edit/Delete payout (`amount`, `date`, `paymentMode`, `paymentText`).

### 1.3 Routes & Delivery Sheet (`route.html`, `route_customer.html` -> `/routes/*`)
- **Routes List & CRUD (`GET/POST/PATCH/DELETE /routes`):**
  - Cards showing route name & assigned customer count (`customerCount`), Add/Edit Route dialog, and Delete confirmation.
- **Route Customers & Reorder (`GET /routes/:id/customers`, `PATCH /routes/:id`, `DELETE /routes/:id/customers/:customerId`):**
  - Displays the **Delivery Sheet** with route totals (`Today Sold`, `Today Empty`, `Bottle Balance`) in dark-navy `McFabSummaryBar`.
  - **Drag-and-drop reordering (`ReorderableListView`)** + Add Customer to Route picker -> persists ordered `customerIds` via `PATCH /routes/:id`.

---

## 2. Packages & Files to Create/Update

### 2.1 Packages & Android Permissions
- [x] Add `flutter_contacts`, `qr_flutter`, `mobile_scanner`, `share_plus` to `pubspec.yaml`.
- [x] Add `READ_CONTACTS` and `CAMERA` permissions to `android/app/src/main/AndroidManifest.xml`.

### 2.2 Core Services & Endpoints
- [x] `lib/core/services/contact_picker_service.dart` — Clean wrapper around `flutter_contacts` returning `{name, phone}`.
- [x] Update `lib/core/network/api_endpoints.dart` with customer status, driver collections/payouts, and route customer delete endpoints.

### 2.3 Customers Feature (`lib/features/customers/`)
- [x] `lib/features/customers/data/models/customer_models.dart` — `CustomerSummary`, `CustomerItem`, `CustomerProductAssignment`, `CustomerQrData`, `InactiveCustomerItem`.
- [x] `lib/features/customers/data/repositories/customer_repository.dart`
- [x] `lib/features/customers/providers/customer_providers.dart`
- [x] `lib/features/customers/presentation/customers_screen.dart` (wired into Bottom Tab 1!)
- [x] `lib/features/customers/presentation/add_edit_customer_screen.dart`
- [x] `lib/features/customers/presentation/customer_detail_screen.dart` (profile, assigned products CRUD, QR preview)
- [x] `lib/features/customers/presentation/inactive_customers_screen.dart`
- [x] `lib/features/customers/presentation/qr_scanner_screen.dart`

### 2.4 Drivers Feature (`lib/features/drivers/`)
- [x] `lib/features/drivers/data/models/driver_models.dart` — `DriverItem`, `DriverCollectionBucket`, `DriverCollectionPayment`, `DriverPayoutSummaryRow`, `DriverPayoutEntry`.
- [x] `lib/features/drivers/data/repositories/driver_repository.dart`
- [x] `lib/features/drivers/providers/driver_providers.dart`
- [x] `lib/features/drivers/presentation/drivers_screen.dart`
- [x] `lib/features/drivers/presentation/driver_payouts_screen.dart`

### 2.5 Routes Feature (`lib/features/routes/`)
- [x] `lib/features/routes/data/models/route_models.dart` — `RouteItem`, `RouteDeliverySheet`, `RouteSheetCustomer`.
- [x] `lib/features/routes/data/repositories/route_repository.dart`
- [x] `lib/features/routes/providers/route_providers.dart`
- [x] `lib/features/routes/presentation/routes_screen.dart`
- [x] `lib/features/routes/presentation/route_delivery_sheet_screen.dart`

### 2.6 Wiring & Tests
- [x] Wire all Phase 4 routes into `lib/app/router/route_names.dart` and `lib/app/router/app_router.dart` (Bottom Tab 1 -> `CustomersScreen`, Drawer -> `RoutesScreen`, `DriversScreen`, `DriverPayoutsScreen`, `InactiveCustomersScreen`).
- [x] Unit & widget tests for `CustomerModels`/`DriverModels`/`RouteModels`, repositories, `CustomersScreen`, `AddEditCustomerScreen`, `DriversScreen`, and `RoutesScreen`.
