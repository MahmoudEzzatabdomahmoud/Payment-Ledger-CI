#!/bin/bash

target_dir="${1:-batches}"
maintainer_id="231018121"
high_value_limit=550

total_tx=0
approved_volume=0
total_issues=0
high_value_tx=0

declare -A cat_tx
declare -A cat_approved
declare -A cat_issues

for file in "$target_dir"/*.csv; do
    [[ -f "$file" ]] || continue

    while IFS=, read -r id category status amount; do
        [[ -z "$id" ]] && continue

        ((total_tx++))
        ((cat_tx[$category]++))

        if [[ "$status" == "APPROVED" ]]; then
            ((approved_volume += amount))
            ((cat_approved[$category] += amount))
        else
            ((total_issues++))
            ((cat_issues[$category]++))
        fi

        (( amount > high_value_limit )) && ((high_value_tx++))
    done < "$file"
done

echo "# Payment Ledger Audit Report"
echo "-Maintainer ID: $maintainer_id"
echo "-Total Transactions: $total_tx"
echo "-Approved Volume: \$$approved_volume"
echo "-Flagged or Declined: $total_issues"
echo "-High-Value Transactions (>$high_value_limit): $high_value_tx"
echo
echo "## Breakdown by Category"

for category in "${!cat_tx[@]}"; do
    issues="${cat_issues[$category]:-0}"
    approved="${cat_approved[$category]:-0}"

    if (( issues > 0 )); then
        label="REVIEW"
    else
        label="CLEAR"
    fi

    printf -- "-%s: %s transactions ($%s approved, %s issues) [%s]\n" \
        "$category" "${cat_tx[$category]}" "$approved" "$issues" "$label"
done | sort

