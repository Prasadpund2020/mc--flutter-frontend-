# Vendor GST billing rollout

This is a companion to the backend SCHEMA_SETUP.md, after Step 2j.
The new backend needs these columns even for vendors whose GST switch is off.
Do not release the backend against the old schema.

## Database preparation

1. Check the environment and MYSQL_URL used by the API. Confirm the intended
   database with `SELECT DATABASE(), @@hostname, @@port;`. Rehearse on a restored
   clone. Verify a backup including data, schema and AUTO_INCREMENT values.
2. Pause API, legacy PHP, jobs and admin writes during cutover. Check free
   space and allow for locks and table copies on large MyISAM tables.
   Record row counts, per-vendor sales, receipts, outstanding amounts,
   invoice numbers, order statuses and stock before changing anything.
3. From the Node backend directory run the following commands in order.
   Inspect the proposed DDL before applying. Stop on unexpected differences.

   ```sh
   node src/db/migrateGst.js --check
   node src/db/migrateGst.js --apply
   node src/db/migrateGst.js --verify
   node src/db/verifySchema.js
   node src/db/preflight.js
   ```

   The standalone GST verification is required. General preflight alone
   does not validate the six new columns. Rehearse a second apply on the
   clone to verify it adds nothing. DDL may commit in stages.

| Table | Additions | Existing rows |
| --- | --- | --- |
| customer_card | gst_percent, gst_amount, sale_gstin | Zero tax, no GSTIN |
| orders | quoted_rate, quoted_gst | No previous quote |
| invoice_number | billing_snapshot | No historical snapshot |
| gst_history | New InnoDB table with vendor, effective date, rate, GSTIN and revision ID | Empty |

No existing engine is converted. No historical tax is inferred from
the vendor profile or product settings. Verify the old counts and balances
still match. Include the new table and columns in backups.

4. Deploy the matching backend and Flutter versions. Require upgraded
   writers before enabling GST. Older clients cannot confirm a taxed sale.
   Do not enable GST while legacy PHP writers are still active.
5. Once rehearsal succeeds, repeat with a fresh backup on the intended
   production target. Use approved test accounts for smoke tests.

## Operating rules

- Profile > GST Billing starts off. Only enable for vendors with one
  applicable rate across all products and local CGST/SGST sales. Confirm
  classification and registration separately. GSTIN format is checked,
  registration validity is not verified. IGST and mixed rates are unsupported.
- The server uses its configured business date. Each save takes effect
  today. Earlier saved deliveries keep their amounts. New entries for a
  date use the last setting effective on that date. For several changes
  on one day the latest revision wins for newly entered sales dated that day.
- Delivery rates are before tax. Each local tax half is rounded to paise
  per sale. Cash, cheque and electronic receipts reduce the balance by the
  amount actually received. An invoice never adds a second charge.
- A changed order price requires customer confirmation at delivery. A
  move across dates with different GST rates is blocked for review.
- New invoice downloads use saved billing data. Older invoices still use
  the legacy calculation and cannot be reconstructed reliably from live
  data alone. Retain original PDFs. Account payments and closing balances
  belong on the statement and are not allocated to individual invoices.

## Rehearsal acceptance checks

Use a test vendor with zero opening balance, one local customer and 31
deliveries of 100 each. Simulate activation on day 16 in a test fixture.
The example rate of 18% is illustrative.

| Expected result | Amount |
| --- | ---: |
| Days 1–15 without GST | 1,500 |
| Days 16–31 before GST | 1,600 |
| CGST | 144 |
| SGST | 144 |
| Invoice, card report and statement billed | 3,388 |
| Payment received | 3,000 |
| Closing due | 388 |

Check an old delivery entered late, a changed pending order, partial
payment, a rate change, disabling GST, editing a taxed quantity, deletion
preview and a new invoice downloaded again after editing a delivery.
Confirm driver and customer accounts cannot change settings.

## Rollback

Pause writes and preserve the current database. Before GST writes, the
previous releases can be restored together while retaining the additions.
After taxed sales, an old backend ignores their GST. Reconcile the ledger,
stock, payments, orders and issued invoices before any rollback. Do not
drop the new fields or restore an older database over new transactions.
