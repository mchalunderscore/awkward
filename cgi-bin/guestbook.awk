#!/bin/sh
set -u

script_dir=$(CDPATH= cd -P "$(dirname "$0")" && pwd)
data_dir=${GUESTBOOK_DATA_DIR:-guestbook}
exec "$script_dir/../locked-awk" "$data_dir/.guestbook.flock" "$script_dir/../awk/guestbook.awk"
