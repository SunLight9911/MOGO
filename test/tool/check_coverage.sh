#!/usr/bin/env bash
# Fail when total line coverage in an lcov.info file is below 60%.
#
# Usage (from the repo root, after `flutter test --coverage`):
#   bash test/tool/check_coverage.sh
#   bash test/tool/check_coverage.sh coverage/lcov.info
#
# Not wired into GitHub Actions here: the CI workflow is owned by a separate
# change. After that workflow exists, add a step:
#   flutter test --coverage
#   bash test/tool/check_coverage.sh
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
lcov="${1:-$root/coverage/lcov.info}"
threshold=60

if [[ ! -f "$lcov" ]]; then
  echo "coverage file not found: $lcov" >&2
  echo "generate it with: flutter test --coverage" >&2
  exit 1
fi

awk -v threshold="$threshold" '
  /^LF:/ { found += substr($0, 4) + 0 }
  /^LH:/ { hit += substr($0, 4) + 0 }
  END {
    if (found == 0) {
      print "no LF records in lcov file" > "/dev/stderr"
      exit 1
    }
    pct = (hit / found) * 100
    printf "line coverage: %d hit / %d found = %.1f%% (gate %.0f%%)\n", hit, found, pct, threshold
    if (pct < threshold) {
      printf "FAIL: %.1f%% is below %.0f%%\n", pct, threshold > "/dev/stderr"
      exit 1
    }
    printf "PASS: %.1f%% meets the %.0f%% line-coverage gate\n", pct, threshold
  }
' "$lcov"
