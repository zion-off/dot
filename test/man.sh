#!/bin/sh
set -u

root=$(cd "$(dirname "$0")/.." && pwd)
page=$root/man/dot.1
fails=0

fail() { echo "man.sh: $*" >&2; fails=$((fails + 1)); }

section() { sed -n "/^\.SH $1/,/^\.SH /p" "$page" | sed 's/\\-/-/g'; }

has_word() { # <text> <word>
  quoted=$(printf '%s' "$2" | sed 's/[][\.*^$/]/\\&/g')
  printf '%s\n' "$1" | grep -qE "(^|[^[:alnum:]-])$quoted([^[:alnum:]-]|\$)"
}

usage=$("$root/bin/dot" help --no-color) || fail "dot help failed"
options=$(section OPTIONS)
names=$(section NAMES)
commands=$(section COMMANDS)

for flag in $(printf '%s\n' "$usage" | sed -n '/^  OPTIONS/,/^$/p' | grep -oE '(^|[[:space:],])--?[a-z][a-z-]*' | tr -d ' ,' | sort -u); do
  has_word "$options" "$flag" || fail "flag $flag is in --help but not in the OPTIONS section of dot.1"
done

for name in $(printf '%s\n' "$usage" | sed -n '/^  NAMES/,/^  OPTIONS/p' | sed '1,2d;$d' | tr ' ' '\n' | grep -E '^[a-z]'); do
  has_word "$names" "$name" || fail "name $name is in --help but not in the NAMES section of dot.1"
done

for cmd in $(printf '%s\n' "$usage" | sed -n '/^  COMMANDS/,/^$/p' | sed '1d' | awk 'NF { print $1 }'); do
  printf '%s\n' "$commands" | grep -qE "^\.TP$" && printf '%s\n' "$commands" | grep -qE "^\.BR? \"?$cmd( |\"|\$)" ||
    fail "command $cmd is not documented in the COMMANDS section of dot.1"
done

groff -man -ww -z "$page" 2>&1 | grep . && fail "groff reported warnings for dot.1"
command -v mandoc >/dev/null 2>&1 && { mandoc -T lint "$page" | grep . && fail "mandoc -T lint reported warnings"; }

[ "$fails" -eq 0 ] && echo "ok: dot.1 matches dot help"
[ "$fails" -eq 0 ]
