#!/bin/sh
set -u

script_dir=$(CDPATH= cd -P "$(dirname "$0")" && pwd)
data_dir=${INCREM_DATA_DIR:-counts}
exec "$script_dir/../locked-awk" "$data_dir/.increment.flock" "$script_dir/../awk/increment.awk"
