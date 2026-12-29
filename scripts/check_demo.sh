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

# The MCP server must start and offer its tool to agents.
printf '%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"smoke","version":"1"}}}' \
  '{"jsonrpc":"2.0","method":"notifications/initialized"}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/list"}' | "$1" --mcp | grep -q '"name":"check_dicom"'
echo "MCP server is working"
