#!/bin/bash
# fetch.sh ROUNDS < addresses : downloads each address whole, ROUNDS times, and says what came: "<sha256> <bytes> <address>" per line.
# For checking that the website gives everybody every file whole.
set -uo pipefail
one() {
  local file; file=$(mktemp)
  if curl -fsS --max-time 900 -A 'TinkerfoldCheck/1 (+https://tinkerfold.com)' -H 'Cache-Control: no-cache' -o "$file" "$1"; then
    echo "$(sha256sum < "$file" | cut -d' ' -f1) $(stat -c %s "$file") $1"
  else
    echo "::error::$1 didn't arrive whole"
  fi
  rm -f "$file"
}
export -f one
addresses=$(tr -s '[:space:]' '\n' | grep -E '^https://(staging\.)?tinkerfold\.com/')
for _ in $(seq "$1"); do xargs -P 6 -I{} bash -c 'one "$1"' _ {} <<< "$addresses"; done
