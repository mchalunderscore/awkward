#!/bin/sh
set -eu
cd "$(dirname "$0")"

key="selftest-$$"
count_dir=$(mktemp -d "${TMPDIR:-/tmp}/awkward-counts.XXXXXX")
place_dir=$(mktemp -d "${TMPDIR:-/tmp}/awkward-place.XXXXXX")
guestbook_dir=$(mktemp -d "${TMPDIR:-/tmp}/awkward-guestbook.XXXXXX")
trap 'rm -rf "$count_dir" "$place_dir" "$guestbook_dir"' EXIT

env INCREM_DATA_DIR="$count_dir" REQUEST_METHOD=GET QUERY_STRING="key=$key" ./cgi-bin/increment.awk | grep -q ">0<"
env INCREM_DATA_DIR="$count_dir" REQUEST_METHOD=POST QUERY_STRING="key=$key" ./cgi-bin/increment.awk | grep -q ">1<"
env INCREM_DATA_DIR="$count_dir" REQUEST_METHOD=GET QUERY_STRING="key=../../bad key" ./cgi-bin/increment.awk | grep -q "/cgi-bin/increment.awk?key=.._.._bad_key"
env INCREM_DATA_DIR="$count_dir" REQUEST_METHOD=DELETE QUERY_STRING="key=$key" ./cgi-bin/increment.awk | grep -q "405 Method Not Allowed"
for _ in 1 2 3 4 5 6 7 8 9 10; do
  env INCREM_DATA_DIR="$count_dir" REQUEST_METHOD=POST QUERY_STRING="key=$key" ./cgi-bin/increment.awk >/dev/null &
done
wait
env INCREM_DATA_DIR="$count_dir" REQUEST_METHOD=GET QUERY_STRING="key=$key" ./cgi-bin/increment.awk | grep -q ">11<"

env PLACE_DATA_DIR="$place_dir" REQUEST_METHOD=GET QUERY_STRING="" ./cgi-bin/place.awk | grep -q "Location: /"
env PLACE_DATA_DIR="$place_dir" REQUEST_METHOD=GET QUERY_STRING="x=2&y=3&c=R" ./cgi-bin/place.awk | grep -q "405 Method Not Allowed"
printf 'x=2&y=3&c=R' | env PLACE_DATA_DIR="$place_dir" REQUEST_METHOD=POST QUERY_STRING="" ./cgi-bin/place.awk | grep -q "ok"
awk 'NR == 4 { ok = (substr($0, 3, 1) == "R") } END { exit ok ? 0 : 1 }' "$place_dir/badge.txt"
env PLACE_DATA_DIR="$place_dir" REQUEST_METHOD=GET QUERY_STRING="badge=1" ./cgi-bin/place.awk | grep -q "Content-Type: image/svg+xml"
printf 'x=88&y=3&c=R' | env PLACE_DATA_DIR="$place_dir" REQUEST_METHOD=POST QUERY_STRING="" ./cgi-bin/place.awk | grep -q "400 Bad Request"
(printf 'x=4&y=4&c=G' | env PLACE_DATA_DIR="$place_dir" REQUEST_METHOD=POST QUERY_STRING="" ./cgi-bin/place.awk >/dev/null) &
(printf 'x=5&y=4&c=B' | env PLACE_DATA_DIR="$place_dir" REQUEST_METHOD=POST QUERY_STRING="" ./cgi-bin/place.awk >/dev/null) &
wait
awk 'NR == 5 { ok = (substr($0, 5, 1) == "G" && substr($0, 6, 1) == "B") } END { exit ok ? 0 : 1 }' "$place_dir/badge.txt"

env GUESTBOOK_DATA_DIR="$guestbook_dir" REQUEST_METHOD=GET QUERY_STRING="" ./cgi-bin/guestbook.awk | grep -q "No entries yet"
env GUESTBOOK_DATA_DIR="$guestbook_dir" REQUEST_METHOD=GET QUERY_STRING="name=Me&date=2026-07-05&message=Hello+awk" ./cgi-bin/guestbook.awk | grep -q "No entries yet"
printf 'name=Me&date=2026-07-05&message=Hello+awk' | env GUESTBOOK_DATA_DIR="$guestbook_dir" REQUEST_METHOD=POST QUERY_STRING="" ./cgi-bin/guestbook.awk | grep -q "2026-07-05"
env GUESTBOOK_DATA_DIR="$guestbook_dir" REQUEST_METHOD=GET QUERY_STRING="" ./cgi-bin/guestbook.awk | grep -q "Hello awk"
printf '%s' 'name=%3Cme%3E&message=%3Cscript%3E' | env GUESTBOOK_DATA_DIR="$guestbook_dir" REQUEST_METHOD=POST QUERY_STRING="" ./cgi-bin/guestbook.awk | grep -q "&lt;script&gt;"
printf 'name=Me&message=' | env GUESTBOOK_DATA_DIR="$guestbook_dir" REQUEST_METHOD=POST QUERY_STRING="" ./cgi-bin/guestbook.awk | grep -q "400 Bad Request"
(printf 'name=A&message=one' | env GUESTBOOK_DATA_DIR="$guestbook_dir" REQUEST_METHOD=POST QUERY_STRING="" ./cgi-bin/guestbook.awk >/dev/null) &
(printf 'name=B&message=two' | env GUESTBOOK_DATA_DIR="$guestbook_dir" REQUEST_METHOD=POST QUERY_STRING="" ./cgi-bin/guestbook.awk >/dev/null) &
wait
env GUESTBOOK_DATA_DIR="$guestbook_dir" REQUEST_METHOD=GET QUERY_STRING="" ./cgi-bin/guestbook.awk | grep -q "one"
env GUESTBOOK_DATA_DIR="$guestbook_dir" REQUEST_METHOD=GET QUERY_STRING="" ./cgi-bin/guestbook.awk | grep -q "two"

echo "ok"
