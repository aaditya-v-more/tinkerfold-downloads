#!/bin/bash
# Puts every file of files.txt ("<sha256> <bytes> <release> <address>" per line) into its release here. Each comes from
# tinkerfold.com and is kept only with the checksum in the list. What is here already stays as it is.
set -euo pipefail
cd "$(dirname "$0")"
failed=0
while read -r sha256 bytes release address <&3; do
  name=${address##*/}; app=${release%-*}
  case $app in handspan) title=Handspan ;; lingveil) title=Lingveil ;; toldit) title=ToldIt ;; *) echo "::error::unknown app in $release"; exit 1 ;; esac
  gh release view "$release" > /dev/null 2>&1 ||
    gh release create "$release" --title "$title ${release##*-}" --notes "The same files as on https://tinkerfold.com/$app/download, where the release notes are too."
  have=$(gh release view "$release" --json assets --jq ".assets[] | select(.name == \"$name\") | .digest")
  if [ "$have" = "sha256:$sha256" ]; then echo "here already: $release $name"; continue; fi
  file=$(mktemp -d)/$name
  if curl -fsSL --retry 5 --retry-all-errors -A 'TinkerfoldCheck/1 (+https://tinkerfold.com)' -o "$file" "$address" &&
     echo "$sha256  $file" | sha256sum --check --status; then
    gh release upload "$release" "$file" --clobber
    echo "added: $release $name, $bytes bytes"
  else
    echo "::error::$release $name didn't arrive with its checksum"; failed=1
  fi
  rm -f "$file"
done 3< files.txt
exit $failed
