#!/usr/bin/env bash
# Smoke tests require only Bash and standard Linux utilities.
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
script="$root/code-rain.sh"
bash -n "$script"
[[ $(bash "$script" --version) == "Code Rain v5" ]]
bash "$script" --help | grep -q -- "--type"

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/samples"
cp "$script" "$tmp/code-rain.sh"
printf '#include <stdio.h>\n' > "$tmp/samples/01-test.c"
printf 'package main\n' > "$tmp/samples/02-test.go"
printf 'ignored HTML\n' > "$tmp/samples/03-ignore.html"
printf '#include <stdio.h>\n\npackage main\n\n' > "$tmp/expected.txt"

bash "$tmp/code-rain.sh" --once --delay 0 > "$tmp/scroll.txt"
bash "$tmp/code-rain.sh" --once --type --delay 0 > "$tmp/type.txt"
cmp "$tmp/expected.txt" "$tmp/scroll.txt"
cmp "$tmp/expected.txt" "$tmp/type.txt"

for args in '--direction sideways' '--delay -1' '--mode invalid' '--font-size 18'; do
    read -r -a parts <<< "$args"
    if bash "$tmp/code-rain.sh" "${parts[@]}" >/dev/null 2>&1; then
        printf 'Expected argument failure: %s\n' "$args" >&2
        exit 1
    fi
done

bash "$script" --once --delay 0 > "$tmp/bundled.txt"
[[ $(wc -l < "$tmp/bundled.txt") -gt 600 ]]
printf 'All Code Rain smoke tests passed.\n'
