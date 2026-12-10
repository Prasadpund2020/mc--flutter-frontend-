# Jar Balance Integrity & Adjust Jar Balance — Architecture & Decision Guide

## 1. Why We Made This Change (The Problem)

Before this update, jar balance handling had four integrity gaps:

1. **Manual overrides during normal deliveries skipped return validation:**
   When a vendor typed a manual `balanceCan` in Daily Entries, the backend skipped checking `emptyCan <= prevBalance + purchaseCan`. For example, with `prevBalance = 0` and `Sold = 0`, a vendor could submit `Empty = 3` with a manual balance and the backend accepted it.
2. **Historical edits overwrote manual balance corrections:**
   If a vendor manually corrected a customer's jar balance (e.g., after physically counting jars at the customer's home) and later edited an older delivery entry, `recalculateProductCardBalances` recalculated every subsequent row from `prevBalance + purchaseCan - emptyCan` — silently erasing the vendor's manual correction because the database had no flag marking that row as a verified checkpoint.
3. **No audit trail for balance corrections:**
   When a customer asked *"Why did my jar balance jump from 4 to 5 on Tuesday?"*, there was no flag, reason/note, or actor ID explaining that it was a physical verification rather than a delivery or software bug.
4. **Inconsistent balance calculation across screens:**
   Customer Summary (`bottleBalance`) could differ from Monthly Card (`latestBalance`) when products had card entries.

---

## 2. The Design Decisions

| Area | Decision | Reason |
| :--- | :--- | :--- |
| **New Customer Default Balance** | Keep default `0` for brand-new customers; keep **Opening Balance** (`Balance Jar of Previous Date`) available for migrating existing customers. | New customers start with 0 jars, while existing customers onboarding to the app may already hold physical jars. |
| **Normal Delivery Entry** | **Jar Balance is read-only** (`prevBalance + sold - empty`) in Daily Entries, and Flutter no longer sends a manual `balanceCan` override. | Prevents accidental typos or bypassing returnable limits during fast daily deliveries. |
| **Return Validation** | Always enforce `emptyCan <= prevBalance + purchaseCan` on both `createCardEntry` and `updateCardEntry` (removed the `balanceCan === undefined` bypass). | Guarantees a customer cannot return more empty jars than they hold plus what was delivered. |
| **Dedicated Adjust Jar Balance** | Added `POST /api/v1/cards/adjust-balance` (Vendor only) and **Adjust Bal** on the customer's Monthly Card. | Separates physical count corrections from daily deliveries, recording `is_manual_balance = 1`, `balance_note`, and `adjusted_by`. |
| **Checkpoint Protection** | `recalculateProductCardBalances` stops (`break`) when it hits a row with `is_manual_balance = 1`. | Editing an older entry before an adjustment updates rows up to the checkpoint without erasing the verified physical count. |
| **Unified Summary** | `customer.service.js` (`getCustomerSummariesForVendor`) computes `bottleBalance` from each returnable product's latest `customer_card.balance_can`, falling back to `customer_product.balance` when no cards exist. | Customer List, Daily Entries, and Monthly Card now show the same jar balance. |

---

## 3. What Happens in Each Scenario

### Scenario A: Normal Daily Delivery
1. Vendor opens **Daily Entries** → selects a customer and returnable product.
2. **Balance** displays the live projected count (`prevBalance + sold - empty`) in a read-only box.
3. If the vendor enters `Empty > prevBalance + Sold`, the backend rejects it with a validation error instead of saving an impossible return.

### Scenario B: Physical Verification / Manual Adjustment
1. Vendor opens the customer's **Monthly Card** (either directly or inside **Customer Details → Card**).
2. With a returnable product selected, the vendor taps **Adjust Bal** (next to the Month/Year selector).
3. Vendor picks the **Verification Date**, enters the **Actual Jar Count** (`>= 0`), and optionally adds a **Reason / Note** (e.g., *"Physical count verified with customer"*).
4. Backend creates a `customer_card` checkpoint row (`purchase_can = 0`, `empty_can = 0`, `balance_can = actualBalance`, `is_manual_balance = 1`, `balance_note`, `adjusted_by = vendorId`) and syncs `customer_product.balance` if it is the latest entry.
5. In the Monthly Card list, that row displays an **`Adjusted`** badge alongside the saved note.

### Scenario C: Editing an Older Entry Before an Adjustment
1. Suppose a customer had a verified adjustment of `5` jars on **Dec 10**.
2. Later, the vendor edits a delivery on **Dec 5**.
3. `recalculateProductCardBalances` recalculates entries on **Dec 5 – Dec 9**, and **stops** when it reaches the **Dec 10** `is_manual_balance = 1` checkpoint — preserving `5` jars and all entries after Dec 10.

---

## 4. Database & Code References

- **Migration (`customer_card` columns `is_manual_balance`, `balance_note`, `adjusted_by`):**
  - `d:\prasad\monthlycards_node_backend\src\db\migrateCardManualBalance.js`
  - Production steps documented in `d:\prasad\monthlycards_node_backend\SCHEMA_SETUP.md` (Step 2f)
- **Backend (`d:\prasad\monthlycards_node_backend`):**
  - `src\services\card.service.js` (`createCardEntry`, `updateCardEntry`, `recalculateProductCardBalances`, `adjustJarBalance`)
  - `src\services\customer.service.js` (`getCustomerSummariesForVendor`)
  - `src\routes\card.routes.js` (`POST /api/v1/cards/adjust-balance`)
- **Flutter (`f:\FlutterProjects\m-card-flutter`):**
  - `lib\features\cards\presentation\daily_entries_screen.dart` (read-only Balance in `_QuickEntrySheet`)
  - `lib\features\cards\presentation\customer_monthly_card_screen.dart` (`Adjust Bal` button, `_AdjustBalanceDialog`, `Adjusted` badge & note)
