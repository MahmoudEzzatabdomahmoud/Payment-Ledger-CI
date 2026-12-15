#!/usr/bin/env bash

failures=0

echo "Phase 1: Structure"

for item in batches scripts tests/sample_batches; do
    if [[ -d "$item" ]]; then
        echo "[PASS] $item"
    else
        echo "[FAIL] $item"
        ((failures++))
    fi
done

echo "Phase 2: Script Syntax"

for script in scripts/*.sh; do
    if bash -n "$script" && [[ -x "$script" ]]; then
        echo "[PASS] $script"
    else
        echo "[FAIL] $script"
        ((failures++))
    fi
done

echo "Phase 3: Secret Scan"

if grep -rnE --exclude='check_ledger.sh' 'CARD_NUMBER=|CVV=|SECRET_KEY=' batches/ scripts/; then
    echo "[FAIL] Secret detected"
    ((failures++))
else
    echo "[PASS] No secrets detected"
fi

echo "Phase 4: CSV Validation"

for file in batches/*.csv; do
    while IFS=, read -r id category status amount extra; do
        if [[ -z "$id" || -z "$category" || -n "$extra" ||
              ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ||
              ! "$amount" =~ ^[0-9]+$ ]] || (( 10#$amount <= 0 )); then
            echo "[FAIL] Invalid CSV: $file"
            ((failures++))
        fi
    done < "$file"
done

echo "Phase 5: Functional Test"

if diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
    echo "[PASS] Functional Test"
else
    echo "[FAIL] Functional Test"
    ((failures++))
fi

if (( failures == 0 )); then
    echo "RESULT: ALL CHECKS PASSED!"
    exit 0
else
    echo "RESULT: $failures CHECKS FAILED!"
    exit 1
fi
