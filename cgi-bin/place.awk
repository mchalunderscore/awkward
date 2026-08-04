#!/bin/sh
set -u

script_dir=$(CDPATH= cd -P "$(dirname "$0")" && pwd)
data_dir=${PLACE_DATA_DIR:-place}
exec "$script_dir/../locked-awk" "$data_dir/.place.flock" "$script_dir/../awk/place.awk"
