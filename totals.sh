#!/bin/bash
# HSA Transaction Summary
#
# Reads transactions-*.csv files in this directory and prints
# a summary of out-of-pocket totals per person and combined.
#
# Usage:
#   ./totals.sh                       summary for everyone
#   ./totals.sh --person <name>       summary for one person only
#   ./totals.sh --list                also list individual transactions
#
# Dependencies: awk, standard shell. No Python, no external tools.
#
# Rows with "VOID" in the notes column are skipped.

set -eu

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

SHOW_LIST=0
PERSON_FILTER=""

while [ $# -gt 0 ]; do
    case "$1" in
        --person)
            shift
            PERSON_FILTER="$1"
            shift
            ;;
        --list)
            SHOW_LIST=1
            shift
            ;;
        -h|--help)
            printf '%s\n' "Usage: ./totals.sh [--person <name>] [--list]"
            exit 0
            ;;
        *)
            printf 'Unknown option: %s\n' "$1" >&2
            exit 1
            ;;
    esac
done

# Find all transaction CSVs
if [ -n "$PERSON_FILTER" ]; then
    FILE_TO_CHECK="$SCRIPT_DIR/transactions-${PERSON_FILTER}.csv"
    if [ ! -f "$FILE_TO_CHECK" ]; then
        printf '%s\n' "No transactions file found for person: $PERSON_FILTER" >&2
        printf '%s\n' "Expected: $FILE_TO_CHECK" >&2
        exit 1
    fi
    FILES="$FILE_TO_CHECK"
else
    FILES=""
    for f in "$SCRIPT_DIR"/transactions-*.csv; do
        [ -f "$f" ] && FILES="$FILES $f"
    done
    # strip leading space
    FILES=$(echo "$FILES" | xargs)
fi

if [ -z "$FILES" ]; then
    printf '%s\n' "No transactions-*.csv files found in $SCRIPT_DIR"
    printf '%s\n' "Copy templates/transactions-template.csv to transactions-<name>.csv to get started."
    exit 0
fi

# Print header
printf '%s\n' "HSA Transaction Summary"
printf '%s\n' "======================="
printf '\n'

# Format money: takes a float like 1234.5 and outputs 1,234.50
format_money() {
    awk -v val="$1" 'BEGIN {
        cents = sprintf("%.2f", val)
        split(cents, p, ".")
        d = p[1]
        c = p[2]
        neg = (substr(d, 1, 1) == "-")
        if (neg) d = substr(d, 2)
        len = length(d)
        out = ""
        while (len > 3) {
            out = "," substr(d, len - 2, 3) out
            len -= 3
        }
        out = substr(d, 1, len) out
        if (neg) out = "-" out
        printf "%s.%s", out, c
    }'
}

# Process each file
GRAND_TOTAL=0
GRAND_COUNT=0

for file in $FILES; do
    filename=$(basename "$file")
    # transactions-alice.csv -> alice
    person=$(echo "$filename" | sed 's/transactions-//; s/\.csv//')
    # Capitalize first letter
    display_name=$(echo "$person" | awk '{print toupper(substr($0,1,1)) tolower(substr($0,2))}')

    # Compute total and count, skipping VOID rows and header
    result=$(awk -F',' '
        NR == 1 { next }
        /VOID/ { next }
        NF < 7 { next }
        {
            amount = $7
            gsub(/[^0-9.]/, "", amount)
            if (amount == "") { next }
            total += amount
            count++
        }
        END {
            printf "%.2f\n%d\n", total, count
        }
    ' "$file")

    total_amount=$(echo "$result" | head -1)
    txn_count=$(echo "$result" | tail -1)
    formatted_total=$(format_money "$total_amount")

    printf '%s\n' "$display_name"
    printf '  Total out-of-pocket:  $%s\n' "$formatted_total"
    printf '  Transactions:               %s\n' "$txn_count"
    printf '\n'

    if [ "$SHOW_LIST" -eq 1 ]; then
        printf '%s\n' "  Transactions:"
        awk -F',' '
            NR == 1 { next }
            /VOID/ { next }
            NF < 7 { next }
            {
                printf "    %s  %s  %-25s  %s\n", $2, $1, $5, $7
            }
        ' "$file" | sort
        printf '\n'
    fi

    GRAND_TOTAL=$(awk -v a="$GRAND_TOTAL" -v b="$total_amount" 'BEGIN { printf "%.2f", a + b }')
    GRAND_COUNT=$((GRAND_COUNT + txn_count))
done

# Print combined total
formatted_grand=$(format_money "$GRAND_TOTAL")

printf '%s\n' "Combined"
printf '  Total out-of-pocket:  $%s\n' "$formatted_grand"
printf '  Transactions:               %s\n' "$GRAND_COUNT"
