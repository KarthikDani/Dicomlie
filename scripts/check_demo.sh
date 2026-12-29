#!/bin/sh
# Runs a built dicomlie on the demo scans and compares its output and exit code.
set -eu
cd "$(dirname "$0")/.."
code=0
"$1" installer/demo > demo-actual.txt || code=$?
diff installer/demo-expected.txt demo-actual.txt
rm demo-actual.txt
# The demo contains faulty series, so 1 is the right answer.
[ "$code" -eq 1 ] || { echo "expected exit code 1, got $code" >&2; exit 1; }
echo "demo output is correct"
