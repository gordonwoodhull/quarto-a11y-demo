#!/usr/bin/env bash
# Check quarto documents for PDF/UA validation failures in pdf and typst formats.
# Usage: ./check-ua.sh file1.qmd [file2.qmd ...]

set -euo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BOLD='\033[1m'
RESET='\033[0m'

if [ $# -eq 0 ]; then
  echo "Usage: $0 file1.qmd [file2.qmd ...]"
  exit 1
fi

any_failure=0

for qmd in "$@"; do
  if [ ! -f "$qmd" ]; then
    echo -e "${RED}File not found: $qmd${RESET}"
    any_failure=1
    continue
  fi

  base="${qmd%.qmd}"
  echo -e "\n${BOLD}=== $qmd ===${RESET}"

  for fmt in pdf typst; do
    exit_code=0
    output=$(quarto render "$qmd" --to "$fmt" 2>&1) || exit_code=$?

    # Check for failure: either non-zero exit code or verapdf FAILED in output
    failed=0
    if [ "$exit_code" -ne 0 ]; then
      failed=1
    fi
    if echo "$output" | grep -q "FAILED"; then
      failed=1
    fi

    if [ "$failed" -eq 1 ]; then
      echo -e "  ${fmt}: ${RED}FAIL${RESET}"
      any_failure=1

      # Extract the relevant error/warning lines
      echo "$output" | grep -E "(WARN:|ERROR:|FAILED|PDF/UA)" | while read -r line; do
        # Strip ANSI codes for cleaner output
        clean=$(echo "$line" | sed 's/\x1b\[[0-9;]*m//g')
        echo "    $clean"
      done
    else
      echo -e "  ${fmt}: ${GREEN}PASS${RESET}"
    fi
  done
done

exit $any_failure
