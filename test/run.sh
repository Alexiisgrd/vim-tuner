#!/bin/sh
# Run the test suite: test/run.sh [path/to/vim]
#
# Vim needs a terminal to read typed keys, so it is started through script(1).
cd "$(dirname "$0")/.." || exit 1
VIM=${1:-vim}
OUT=$(mktemp)
CMD="TUNER_TEST_OUT='$OUT' '$VIM' -Nu NONE -i NONE -S test/run.vim"
if script --version 2>/dev/null | grep -q util-linux; then
  script -qec "$CMD" /dev/null </dev/null >/dev/null 2>&1
else
  script -q /dev/null sh -c "$CMD" </dev/null >/dev/null 2>&1
fi
if [ -s "$OUT" ]; then
  cat "$OUT"
  tail -n 1 "$OUT" | grep -q '^PASSED'
  status=$?
else
  echo "no test report: Vim did not finish"
  status=1
fi
rm -f "$OUT"
exit $status
