#!/bin/sh
set -eu

if [ "$#" -ne 2 ]; then
  printf 'Usage: %s <feature|fix|update|content|docs|refactor> "<summary>"\n' "$0" >&2
  exit 2
fi

intent=$1
case "$intent" in
  feature|fix|update|content|docs|refactor) ;;
  *)
    printf 'Unknown branch intent: %s\n' "$intent" >&2
    exit 2
    ;;
esac

export LC_ALL=C
slug=$(printf '%s' "$2" | tr 'A-Z' 'a-z' | tr -cs 'a-z0-9' '-' | sed 's/^-//; s/-$//')
if [ -z "$slug" ]; then
  printf 'The summary needs at least one ASCII letter or digit.\n' >&2
  exit 2
fi

git check-ref-format --branch "$intent/$slug"
