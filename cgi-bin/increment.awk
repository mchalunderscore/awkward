#!/usr/bin/awk -f

BEGIN {
  data_dir = ENVIRON["INCREM_DATA_DIR"]
  if (data_dir == "") data_dir = "counts"
  if (!ensure_dir(data_dir)) {
    server_error("data dir unavailable")
    exit
  }

  method = ENVIRON["REQUEST_METHOD"]
  if (method == "") method = "GET"
  if (method != "GET" && method != "POST") {
    method_not_allowed("GET, POST")
    exit
  }

  key = clean_key(query_value(ENVIRON["QUERY_STRING"], "key", "changeme"))
  file = data_dir "/" key ".txt"

  lock = data_dir "/.increment.lock"
  if (!acquire_lock(lock)) {
    service_unavailable()
    exit
  }
  count = read_count(file)

  if (method == "POST") {
    count++
    save_count(file, count)
  }
  release_lock(lock)

  print "Content-Type: text/html; charset=utf-8"
  print "Cache-Control: no-store"
  print ""

  badge(key, count)
}

function query_value(qs, name, fallback, parts, pair, n, i, eq, k) {
  n = split(qs, parts, "&")
  for (i = 1; i <= n; i++) {
    eq = index(parts[i], "=")
    k = eq ? substr(parts[i], 1, eq - 1) : parts[i]
    if (k == name) return url_decode(eq ? substr(parts[i], eq + 1) : "")
  }
  return fallback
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

function clean_key(raw) {
  gsub(/[^A-Za-z0-9_.-]/, "_", raw)
  if (raw == "" || raw == "." || raw == "..") raw = "changeme"
  return substr(raw, 1, 64)
}

function html(s) {
  gsub(/&/, "\\&amp;", s)
  gsub(/</, "\\&lt;", s)
  gsub(/>/, "\\&gt;", s)
  gsub(/"/, "\\&quot;", s)
  return s
}

function read_count(path, n) {
  if ((getline n < path) <= 0) n = 0
  close(path)
  return int(n)
}

function save_count(path, count) {
  print count > path
  close(path)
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

function badge(key, count) {
  print "<!doctype html>"
  print "<html lang=\"en\" style=\"margin:0;overflow:hidden;background:transparent\">"
  print "<head>"
  print "<title>increment.awk</title>"
  print "<meta charset=\"utf-8\">"
  print "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">"
  print "<style>"
  print "html{image-rendering:pixelated;color-scheme:light}"
  print "body{margin:0;font-family:'MS Sans Serif',Arial,sans-serif;font-size:10px;color:#000}"
  print ".badge{width:88px;height:31px;box-sizing:border-box;background:#d4d0c8;border:1px solid #fff;border-right-color:#404040;border-bottom-color:#404040;position:relative;overflow:hidden}"
  print ".display{position:absolute;left:3px;top:2px;width:66px;height:15px;box-sizing:border-box;background:#fff;border:1px solid #404040;border-right-color:#fff;border-bottom-color:#fff;font-size:14px;line-height:14px;text-align:right;padding-right:2px;white-space:nowrap;overflow:hidden}"
  print "form{position:absolute;right:3px;top:2px;width:15px;height:15px;margin:0}"
  print "button{width:15px;height:15px;margin:0;padding:0;border:1px solid #fff;border-right-color:#404040;border-bottom-color:#404040;background:#d4d0c8;cursor:pointer;font-size:9px;line-height:9px}"
  print "button:active{border:1px solid #404040;border-right-color:#fff;border-bottom-color:#fff}"
  print ".brand{position:absolute;left:0;right:0;bottom:1px;text-align:center;color:#777;font-size:8px;line-height:8px;text-decoration:none}"
  print ".sr{position:absolute;width:1px;height:1px;overflow:hidden;clip:rect(0,0,0,0)}"
  print "</style>"
  print "</head>"
  print "<body>"
  print "<div class=\"badge\">"
  print "<div class=\"display\"><span class=\"sr\">this page has </span><span id=\"count\">" count "</span><span class=\"sr\"> increments</span></div>"
  print "<form action=\"/cgi-bin/increment.awk?key=" html(key) "\" method=\"POST\">"
  print "<button type=\"submit\" title=\"increment this page\">&#9650;<span class=\"sr\">increment this page</span></button>"
  print "</form>"
  print "<a class=\"brand\" href=\"/\" target=\"_blank\" title=\"powered by increment.awk\">increment.awk</a>"
  print "</div>"
  print "<script>"
  print "var f=document.forms[0],d=document.querySelector('.display'),c=document.getElementById('count'),n=parseInt(c.textContent,10)||0,busy=false;"
  print "f.onsubmit=function(e){if(e)e.preventDefault();if(busy)return false;busy=true;var old=n;n++;c.textContent=''+n;d.style.color='#808080';var x=new XMLHttpRequest();x.open('POST',f.action,true);x.setRequestHeader('Content-Type','application/x-www-form-urlencoded');x.onreadystatechange=function(){if(x.readyState==4){busy=false;var s=x.getResponseHeader('Status')||'';if((s&&s.charAt(0)!='2')||x.status<200||x.status>=300){n=old;c.textContent=''+n;d.style.color='#b00020'}else d.style.color='#000'}};x.send('increment=1');return false};"
  print "</script>"
  print "</body>"
  print "</html>"
}
