#!/bin/sh
# Esegue le prove fuori da Studio. Serve "luau" (https://github.com/luau-lang/luau/releases).
# Uso, dalla cartella buco: sh tests/run.sh
set -e
dir=$(dirname "$0")
out=$(mktemp)
awk -v cfg="$dir/../src/shared/Config.luau" -v ev="$dir/../src/shared/Events.luau" '
/--@@CONFIG@@/ { while ((getline line < cfg) > 0) print line; next }
/--@@EVENTS@@/ { while ((getline line < ev) > 0) print line; next }
{ print }' "$dir/events.luau" > "$out"
"${LUAU:-luau}" "$out"
rm -f "$out"
