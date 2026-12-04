# Phase 7: Dashboard Analytics, Reports (`fl_chart` + Downloads), GST Invoices & Statements

> **Goal:** Deliver Vendor & Customer KPI Dashboards (`/api/v1/dashboard/*`), the Reports screen (`Bottom Tab 3` matching Proposed UI Image 1 Screen 4 with `Daily | Monthly | Custom` tabs, `fl_chart` bar graph, `Summary` KPIs & downloadable PDF/CSV reports across Card, Payment, and Driver reports), GST Invoices (`/api/v1/invoices/*`), and Customer Statements (`/api/v1/statements/*`).

---

## 1. Backend API Support vs Legacy APK & Proposed UI Parity

### 1.1 Dashboards (`/api/v1/dashboard/vendor` & `/customer` vs `dashboard.html`)

| Legacy APK (`dashboard.html`) | Node.js Backend (`dashboard.service.js`) | Phase 7 Flutter UI |
| :--- | :--- | :--- |
| Overall Stock & Customers (`Total Active Customers`, `Stock Qty`, `Purchase Value`, `Sale Value`, `Estimated Profit`, `Total Credit Given`) | `GET /api/v1/dashboard/vendor?fromDate=&toDate=` returns `currency, range, stock, customers, sales, operations` | `DashboardScreen`: Hero KPI grid (Stock, Active Customers, Pending Orders, Total Receivables, Stock Value & Profit) |
| Period Sales Report (`from_date` to `to_date`: New Customers, Sold Qty, Sale Amount, Profit, Received, Pending, Expenses) | `range`, `customers.newCustomersInRange`, `sales.*`, `operations.periodExpenseAmount` | Interactive Date-Range selector (`Today | This Month | Custom Range`) with instant KPI refresh |
| Customer Home Summary | `GET /api/v1/dashboard/customer` returns `financials`, `bottles`, `todayActivity` | Customer-scoped KPI cards (`Total Billed`, `Paid`, `Due/Advance`, `Bottle Balance`, `Deposits`, `Dispensers`, `Today Delivered`, `Pending Orders`) |

### 1.2 Reports (`Bottom Tab 3` — Proposed UI Screen 4 vs `/api/v1/reports/*`)

| Proposed UI / Legacy APK | Node.js Backend (`report.validator.js` / `report.service.js`) | Phase 7 Flutter UI |
| :--- | :--- | :--- |
| `Daily \| Monthly \| Custom` segmented tabs (Proposed UI Screen 4) | `fromDate`, `toDate`, `format=json\|csv\|pdf` (Pro gated for multi-day & downloads) | `ReportsScreen` (`Bottom Tab 3`): `McSegmentedTabs(Daily \| Monthly \| Custom)` + Report Category chips (`Jar Sales`, `Payments`, `Drivers`) |
| Bar chart card (`Mon`–`Sun` + dark navy tooltip) | Computed directly from returned daily entries / customer deliveries or payments in range | `fl_chart` `BarChart` card with blue rounded bars & dark-navy touched bar tooltip |
| `Summary` 3-column metrics (`Total Sold`, `Balance`, `Amount` / `Collected`) | `grandTotals` on `/reports/cards`, `/reports/payments`, `/reports/drivers` | 3-column `Summary` card matching Proposed UI Screen 4 + itemized customer/driver cards below |
| `Recent Reports` download tiles (`PDF` / `CSV`) | `GET /reports/{cards\|payments\|drivers}?format=pdf\|csv` | `McReportListTile` cards with one-tap `FileDownloadService` (authenticated `ApiClient.downloadBytes` -> temp/app file -> open/share) |

### 1.3 Invoices & Statements (`/api/v1/invoices/*` & `/statements/*` vs `invoice.html`, `statement.html`)

| Legacy APK (`invoice.html` / `statement.html`) | Node.js Backend (`invoice.service.js`, `statement.service.js`) | Phase 7 Flutter UI |
| :--- | :--- | :--- |
| Select Customer, Date Range, Products, `GST Invoice` toggle, Invoice No., Preview & Download PDF | `GET /invoices/next-number`, `GET /invoices/preview`, `POST /invoices`, `GET /invoices`, `GET /invoices/:id/pdf` | `InvoicesScreen`: History list + `Create Invoice Sheet` (Preview itemized GST/SGST/CGST breakdown, Customer GST input, Auto Invoice No, Persist & Download PDF) |
| Customer & Batch Statements (`fromMonth`..`toMonth`, `Opening Balance`, Month-by-Month `Qty/Billed/Paid/Closing`, PDF download) | `GET /statements/customer/:id?fromMonth=&toMonth=&format=json\|pdf`, `GET /statements/batch` | `StatementsScreen`: Customer & Month Range selector, Opening/Closing summary card, monthly breakdown rows, and Download Statement PDF action |

---

## 2. File Implementation Checklist

### Dependencies, Endpoints & Core Downloader
- [x] Add `fl_chart`, `path_provider`, `open_filex` to `pubspec.yaml`
- [x] Add `reportByType` (`cards|payments|drivers`) or use existing endpoints in `lib/core/network/api_endpoints.dart`
- [x] Build `lib/core/services/file_download_service.dart` (saves `Uint8List` or `String` CSV via `path_provider` and opens with `open_filex` or shares via `SharePlus`)

### Data Layer & State (`lib/features/dashboard/`, `reports/`, `billing/`)
- [x] `lib/features/dashboard/data/models/dashboard_models.dart`, `repositories/dashboard_repository.dart`, `providers/dashboard_providers.dart`
- [x] `lib/features/reports/data/models/report_models.dart`, `repositories/report_repository.dart`, `providers/report_providers.dart`
- [x] `lib/features/billing/data/models/billing_models.dart`, `repositories/billing_repository.dart`, `providers/billing_providers.dart`

### Presentation Screens
- [x] `lib/features/dashboard/presentation/dashboard_screen.dart` (Vendor & Customer Dashboards + date-range picker)
- [x] `lib/features/reports/presentation/reports_screen.dart` (`Bottom Tab 3`: Proposed UI Image 1 Screen 4 layout with `fl_chart` BarChart, `Daily | Monthly | Custom`, `Summary`, `Recent Reports`, and Card/Payment/Driver category switch)
- [x] `lib/features/billing/presentation/invoices_screen.dart` (Saved GST invoices list, Invoice Preview & Create sheet, PDF download)
- [x] `lib/features/billing/presentation/statements_screen.dart` (Customer multi-month Statement viewer & PDF download)

### Routing & Verification
- [x] Add routes (`dashboard`, `invoices`, `statements`) in `lib/app/router/route_names.dart`
- [x] Wire `ReportsScreen` to `Bottom Tab 3` (`RouteNames.reportsPath`), `DashboardScreen`, `InvoicesScreen`, and `StatementsScreen` in `lib/app/router/app_router.dart`
- [x] Unit/repository & widget tests (`test/features/reports/phase7_models_and_repos_test.dart`, `test/features/reports/phase7_screens_test.dart`)
- [x] Run `flutter analyze` (0 issues) and `flutter test` (100% pass)
