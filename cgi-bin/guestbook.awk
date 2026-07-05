#!/usr/bin/awk -f

BEGIN {
  data_dir = ENVIRON["GUESTBOOK_DATA_DIR"]
  if (data_dir == "") data_dir = "guestbook"
  if (!ensure_dir(data_dir)) {
    server_error("data dir unavailable")
    exit
  }
  file = data_dir "/entries.tsv"
  lock = data_dir "/.guestbook.lock"

  method = ENVIRON["REQUEST_METHOD"]
  if (method == "") method = "GET"
  if (method != "GET" && method != "POST") {
    method_not_allowed("GET, POST")
    exit
  }

  if (!acquire_lock(lock)) {
    service_unavailable()
    exit
  }

  if (method == "POST") {
    qs = ENVIRON["QUERY_STRING"]
    name = clean(query_value(qs, "name"), 40)
    date = clean(query_value(qs, "date"), 10)
    message = clean(query_value(qs, "message"), 240)

    if (message == "") {
      release_lock(lock)
      bad_request()
      exit
    }
    if (name == "") name = "anonymous"
    if (date !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/) date = ""
    print name "\t" date "\t" message >> file
    close(file)
  }

  full = method == "GET" && query_value(ENVIRON["QUERY_STRING"], "full") == "1"
  load_entries()
  release_lock(lock)

  print "Content-Type: text/html; charset=utf-8"
  print "Cache-Control: no-cache"
  print ""
  if (full) full_page()
  else entries(20)
}

function query_value(qs, name, parts, pair, n, i, eq, k) {
  n = split(qs, parts, "&")
  for (i = 1; i <= n; i++) {
    eq = index(parts[i], "=")
    k = eq ? substr(parts[i], 1, eq - 1) : parts[i]
    if (k == name) return url_decode(eq ? substr(parts[i], eq + 1) : "")
  }
  return ""
}

function url_decode(s, i, out, ch, h, n) {
  gsub(/\+/, " ", s)
  for (i = 1; i <= length(s); i++) {
    ch = substr(s, i, 1)
    if (ch == "%" && i + 2 <= length(s)) {
      h = substr(s, i + 1, 2)
      n = hex(h)
      if (n >= 0) {
        out = out sprintf("%c", n)
        i += 2
      } else {
        out = out ch
      }
    } else {
      out = out ch
    }
  }
  return out
}

function hex(s, hi, lo) {
  hi = index("0123456789ABCDEF", toupper(substr(s, 1, 1))) - 1
  lo = index("0123456789ABCDEF", toupper(substr(s, 2, 1))) - 1
  return (hi < 0 || lo < 0) ? -1 : hi * 16 + lo
}

function clean(s, max) {
  gsub(/[[:cntrl:]\t]/, " ", s)
  gsub(/  +/, " ", s)
  sub(/^ +/, "", s)
  sub(/ +$/, "", s)
  return substr(s, 1, max)
}

function html(s) {
  gsub(/&/, "\\&amp;", s)
  gsub(/</, "\\&lt;", s)
  gsub(/>/, "\\&gt;", s)
  gsub(/"/, "\\&quot;", s)
  return s
}

function ensure_dir(path) {
  return system("mkdir -p " shell_quote(path) " 2>/dev/null") == 0
}

function acquire_lock(path, i) {
  for (i = 0; i < 50; i++) {
    if (system("mkdir " shell_quote(path) " 2>/dev/null") == 0) return 1
    system("sleep 0.05")
  }
  return 0
}

function release_lock(path) {
  system("rmdir " shell_quote(path) " 2>/dev/null")
}

function shell_quote(s, q) {
  q = sprintf("%c", 39)
  gsub(q, q "\\" q q, s)
  return q s q
}

function bad_request() {
  print "Status: 400 Bad Request"
  print "Content-Type: text/plain; charset=utf-8"
  print ""
  print "message required"
}

function method_not_allowed(allow) {
  print "Status: 405 Method Not Allowed"
  print "Allow: " allow
  print "Content-Type: text/plain; charset=utf-8"
  print ""
  print "method not allowed"
}

function service_unavailable() {
  print "Status: 503 Service Unavailable"
  print "Retry-After: 1"
  print "Content-Type: text/plain; charset=utf-8"
  print ""
  print "busy"
}

function server_error(message) {
  print "Status: 500 Internal Server Error"
  print "Content-Type: text/plain; charset=utf-8"
  print ""
  print message
}

function load_entries(    line) {
  while ((getline line < file) > 0) rows[++row_count] = line
  close(file)
}

function full_page() {
  print "<!doctype html>"
  print "<html lang=\"en\">"
  print "<head>"
  print "<meta charset=\"utf-8\">"
  print "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">"
  print "<title>guestbook.awk</title>"
  print "<style>body{max-width:720px;margin:40px auto;padding:0 16px;font-family:system-ui,sans-serif;line-height:1.4}li{margin-bottom:6px}time{color:#555}</style>"
  print "</head>"
  print "<body>"
  print "<h1>guestbook.awk</h1>"
  entries(0)
  print "</body>"
  print "</html>"
}

function entries(limit,    i, start, cols, date, message) {
  if (!row_count) {
    print "<p class=\"empty\">No entries yet.</p>"
    return
  }

  start = limit ? row_count - limit + 1 : 1
  if (start < 1) start = 1
  print "<ol class=\"guestbook-entries\" reversed>"
  for (i = row_count; i >= start; i--) {
    split(rows[i], cols, "\t")
    date = cols[2]
    message = cols[3]
    if (message == "") {
      message = date
      date = ""
    }
    if (date == "") print "<li><strong>" html(cols[1]) "</strong>: " html(message) "</li>"
    else print "<li><strong>" html(cols[1]) "</strong> <time>" html(date) "</time>: " html(message) "</li>"
  }
  print "</ol>"
}
