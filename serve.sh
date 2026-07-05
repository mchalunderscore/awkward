#!/bin/sh
set -eu
cd "$(dirname "$0")" || exit 1
mkdir -p counts place guestbook
exec python3 -m http.server --cgi "${PORT:-8000}"
