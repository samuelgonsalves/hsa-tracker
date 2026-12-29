# HSA Transaction Schema

## File Naming

- `transactions-<name>.csv` — one file per person (e.g. `transactions-alice.csv`)
- `templates/transactions-template.csv` — empty template with header row only

Use any lowercase name for each person (first name, initial, nickname). The
`totals.sh` script auto-discovers all `transactions-*.csv` files in the
directory. The `<name>` in the filename determines the person prefix used in
`transaction_id` (see below).

Each file is a plain CSV. One row per transaction.

## Columns

| Column | Required | Format | Example | Description |
|---|---|---|---|---|
| `transaction_id` | Yes | `NAME-#####` | `ALICE-00001` | Unique sequential ID per person. The prefix is the uppercase filename name. Never reused. |
| `date_of_service` | Yes | `YYYY-MM-DD` | `2026-01-15` | Date you received the care. ISO format only. |
| `date_paid` | Yes | `YYYY-MM-DD` | `2026-01-15` | Date you paid. ISO format only. |
| `provider_name` | Yes | Free text | `Walgreens Pharmacy` | Who provided the service. |
| `provider_type` | Yes | Enum | `pharmacy` | One of: pharmacy, dental, medical, vision, mental_health |
| `description` | Yes | Free text | `Amoxicillin prescription` | What the charge was for. |
| `amount` | Yes | Number | `12.84` | USD, two decimals, no `$` or commas. |
| `payment_method` | Yes | Enum | `credit` | One of: cash, credit, debit, check |
| `receipt_ref` | No | Free text | `57` | ID of the receipt in your receipt store (e.g. Paperless document number). |
| `receipt_location` | No | Free text | `paperless` | Where the receipt lives. Change this if you switch systems. |
| `notes` | No | Free text | `FSA eligible too` | Any extra context. Mark voided rows with `VOID` here. |

## Formatting Rules

1. **ISO dates only** — always `YYYY-MM-DD`. Never `3/14/26` or `March 14, 2026`.
2. **Plain numbers** — `12.84`, not `$12.84` or `12.84 USD`. No commas in large amounts: `1200.00`, not `1,200.00`.
3. **Append-only** — new rows go at the bottom. Never reorder.
4. **Never delete a row** — if a transaction is wrong or reversed, add `VOID` to the `notes` column. The totals script skips voided rows.
5. **Sequential IDs** — `ALICE-00001`, `ALICE-00002`, etc. The prefix matches the filename (uppercase). Never reuse a number, even for voided rows.
6. **No commas in free-text fields** — the scripts use awk which does not handle quoted CSV fields. Use dashes or semicolons instead. See `README.md` Limitations section for details.
7. **One row per transaction** — if a provider visit has multiple line items, combine them into one row with the total amount.

## Reimbursement (Future)

Reimbursement columns are intentionally omitted for now. When you start reimbursing yourself, add these columns:

- `reimbursed` — `no` / `yes` / `partial`
- `reimbursement_date` — `YYYY-MM-DD`, blank if not yet
- `reimbursement_amount` — plain number, blank if none

The `totals.sh` script will need updating at that point to track reimbursed vs. unreimbursed balances.
