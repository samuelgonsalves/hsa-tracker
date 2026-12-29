#!/bin/bash
# HSA Add Transaction
#
# Appends a row to transactions-<name>.csv. Creates the file if it doesn't exist.
#
# Usage:
#   ./add-transaction.sh <name> <date_of_service> <date_paid> <provider_name> <provider_type> <description> <amount> <payment_method> [receipt_ref] [receipt_location] [notes]
#
# Example:
#   ./add-transaction.sh alice 2026-01-15 2026-01-15 "Walgreens Pharmacy" pharmacy "Amoxicillin" 12.84 credit
#
# Receipt ref defaults to empty (fill in your receipt store's ID, e.g. Paperless doc number).
# Receipt location defaults to "paperless".
# Notes default to empty.

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
HEADER="transaction_id,date_of_service,date_paid,provider_name,provider_type,description,amount,payment_method,receipt_ref,receipt_location,notes"

if [ $# -lt 8 ]; then
    printf '%s\n' "Usage: ./add-transaction.sh <name> <date_of_service> <date_paid> <provider_name> <provider_type> <description> <amount> <payment_method> [receipt_ref] [receipt_location] [notes]"
    exit 1
fi

PERSON=$(echo "$1" | tr '[:upper:]' '[:lower:]')
DOS="$2"
DATE_PAID="$3"
PROVIDER_NAME="$4"
PROVIDER_TYPE="$5"
DESCRIPTION="$6"
AMOUNT="$7"
PAYMENT_METHOD="$8"
RECEIPT_REF="${9:-}"
RECEIPT_LOCATION="${10:-paperless}"
NOTES="${11:-}"

FILE="$SCRIPT_DIR/transactions-${PERSON}.csv"
PREFIX=$(echo "$PERSON" | tr '[:lower:]' '[:upper:]')

# Create file if it doesn't exist
if [ ! -f "$FILE" ]; then
    printf '%s\n' "$HEADER" > "$FILE"
fi

# Generate next ID
LAST_NUM=$(awk -F',' -v prefix="$PREFIX" '
    NR == 1 { next }
    {
        id = $1
        sub(prefix "-", "", id)
        gsub(/[^0-9]/, "", id)
        if (id + 0 > max) max = id + 0
    }
    END { printf "%05d", max + 1 }
' "$FILE")

NEW_ID="${PREFIX}-${LAST_NUM}"

# Default receipt_ref if not provided
if [ -z "$RECEIPT_REF" ]; then
    RECEIPT_REF=""
fi

# Escape commas in free-text fields
escape_csv() {
    case "$1" in
        *,*) printf '"%s"' "$1" ;;
        *) printf '%s' "$1" ;;
    esac
}

ROW="${NEW_ID},${DOS},${DATE_PAID},$(escape_csv "$PROVIDER_NAME"),${PROVIDER_TYPE},$(escape_csv "$DESCRIPTION"),${AMOUNT},${PAYMENT_METHOD},$(escape_csv "$RECEIPT_REF"),$(escape_csv "$RECEIPT_LOCATION"),$(escape_csv "$NOTES")"

printf '%s\n' "$ROW" >> "$FILE"

printf 'Added: %s\n' "$ROW"
