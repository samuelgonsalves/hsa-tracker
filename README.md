# HSA Out-of-Pocket Tracker

A durable, system-independent way to track HSA-eligible out-of-pocket medical
expenses for long-term reimbursement. Designed to last 15+ years and work
without any specific software, AI, or cloud service.

## Who This Is For

Anyone tracking HSA-eligible expenses for themselves and/or family members.
One CSV file per person.

## How It Works

- **Source of truth**: plain CSV files (`transactions-<name>.csv`), one per person.
- **Receipts**: stored in Paperless (or any document manager). Linked by a stable ID in the `receipt_ref` column.
- **Totals**: run `./totals.sh` to see out-of-pocket totals at any time.
- **Version control**: git tracks the system (docs, script, schema, template). Transaction data is gitignored and backed up manually.

## Setup

1. Copy the template for each person:

```
cp templates/transactions-template.csv transactions-alice.csv
cp templates/transactions-template.csv transactions-bob.csv
```

Use any lowercase name (first name, initial, nickname — your choice). The
script auto-discovers all `transactions-*.csv` files in this directory.

2. Start adding transactions (see below).

3. Check totals anytime:

```
./totals.sh
```

## Files

```
hsa-tracker/
  README.md                          <- this file
  schema.md                          <- column definitions and formatting rules
  add-transaction.sh                 <- appends a row to a person's CSV (creates file if needed)
  totals.sh                          <- prints out-of-pocket summaries from the CSVs
  transactions-<name>.csv            <- your data, one file per person (NOT in git)
  templates/
    transactions-template.csv        <- empty template with header (tracked in git)
  .gitignore                         <- excludes data files from git
```

## Quick Start

### Adding a Transaction

Use `add-transaction.sh` with the person's name and the required fields:

```
./add-transaction.sh <name> <date_of_service> <date_paid> <provider_name> <provider_type> <description> <amount> <payment_method> [receipt_ref] [receipt_location] [notes]
```

Example:

```
./add-transaction.sh alice 2026-01-15 2026-01-15 "Walgreens Pharmacy" pharmacy "Amoxicillin" 12.84 credit
```

This auto-generates the next sequential `transaction_id` and appends the row.
If the file doesn't exist yet, it creates it with a header row. `receipt_ref`
defaults to empty (fill in your receipt store's ID, e.g. the Paperless document
number), `receipt_location` defaults to `paperless`, and `notes` defaults to
empty.

You can also edit the CSV directly in any spreadsheet or text editor. See
`schema.md` for full column definitions.

### Checking Totals

```
./totals.sh
```

Output:

```
HSA Transaction Summary
=======================

Alice
  Total out-of-pocket:  $1,234.56
  Transactions:               42

Bob
  Total out-of-pocket:  $890.12
  Transactions:               31

Combined
  Total out-of-pocket:  $2,124.68
  Transactions:               73
```

Other options:

```
./totals.sh --person alice    # one person only
./totals.sh --list            # also list individual transactions
```

### Linking Receipts (Paperless)

1. In Paperless, tag each HSA receipt (e.g. `hsa`, `hsa-alice`).
2. In the CSV, set `receipt_ref` to the receipt's ID (e.g. the Paperless document number) and `receipt_location` to `paperless`.

If you ever switch from Paperless to another system:

1. Export your documents from Paperless (bulk export preserves original filenames).
2. Import into the new system, keeping the same document titles.
3. Update the `receipt_location` column in the CSV to the new store name.

The `receipt_ref` ID never changes, so your transaction history stays intact.

## Rules

See `schema.md` for the full column reference and formatting rules. Key points:

1. **ISO dates only** (`YYYY-MM-DD`).
2. **Plain numbers** for amounts (`12.84`, not `$12.84`).
3. **Append-only** — new rows go at the bottom.
4. **Never delete a row** — mark it `VOID` in the `notes` column instead.
5. **Sequential IDs** — never reuse a `transaction_id`.
6. **No commas in free-text fields** — see Limitations below.

## Limitations

The scripts (`totals.sh`, `add-transaction.sh`) use awk to parse CSV files.
awk does not understand quoted CSV fields — it splits on every comma,
including commas inside double-quoted values. This means a value like
`"Office visit with Dr. Smith, MD"` will break the column alignment and
cause rows to be miscounted or skipped.

**Workaround**: avoid commas in free-text fields (`provider_name`,
`description`, `receipt_ref`, `receipt_location`, `notes`). Use dashes,
semicolons, or other punctuation instead:

```
"Office visit - Dr. Smith MD"
```

## Backups

The CSV files are NOT tracked in git. Back them up yourself:

- **Recommended**: copy `transactions-*.csv` and your receipts to cloud storage (iCloud, Google Drive, Dropbox) or an external drive at least annually.
- **Receipts**: Paperless should be backed up per its own documentation. If you keep local copies in `receipts/`, back those up too.
- **Git repo**: push to a private GitHub repo for off-site backup of the system files (docs, script, schema, template).

## Longevity

This system is designed to survive:

- **Tool changes**: CSV opens in Excel, Numbers, Google Sheets, LibreOffice, plain text editors, or any programming language. No lock-in.
- **AI unavailability**: everything is human-readable. No dependency on any AI or API.
- **Receipt store changes**: the `receipt_ref` / `receipt_location` split means you can swap Paperless for anything else without touching transaction data.
- **File format obsolescence**: CSV has been a standard since the 1980s and will outlive proprietary formats.
- **Personnel changes**: the README and schema are self-documenting. A spouse, executor, or accountant can understand the system without explanation.

## Future: Reimbursement Tracking

When you start reimbursing yourself from the HSA, add these columns to the CSV
and to `schema.md`:

- `reimbursed` — `no` / `yes` / `partial`
- `reimbursement_date` — `YYYY-MM-DD`
- `reimbursement_amount` — plain number

Then update `totals.sh` to show reimbursed vs. unreimbursed balances. Until
then, the `notes` column can be used to manually annotate reimbursements.
