#!/usr/bin/awk -f

BEGIN {
    WIDTH = 88
    HEIGHT = 31
    DATA_DIR = env("PLACE_DATA_DIR", "place")
    BOARD = DATA_DIR "/badge.txt"
    LOCK = DATA_DIR "/.place.lock"

    init_colors()
    if (!ensure_dir(DATA_DIR)) {
        server_error("data dir unavailable")
        exit
    }

    method = env("REQUEST_METHOD", "GET")
    qs = env("QUERY_STRING", "")
    if (method == "GET" && has_param(qs, "badge", "1")) {
        if (!acquire_lock(LOCK)) {
            service_unavailable()
            exit
        }
        ensure_board()
        release_lock(LOCK)
        render_badge()
        exit
    }

    if (method == "POST") {
        parsed = parse_update(read_body())
        if (parsed != 1) {
            bad_request()
            exit
        }
        if (!acquire_lock(LOCK)) {
            service_unavailable()
            exit
        }
        ensure_board()
        update_pixel(update_x, update_y, update_c)
        release_lock(LOCK)
        ok()
        exit
    }

    if (method == "GET") {
        if (has_name(qs, "x") || has_name(qs, "y") || has_name(qs, "c")) {
            method_not_allowed("POST")
            exit
        }
        redirect_home()
        exit
    }

    method_not_allowed("GET, POST")
}

function env(name, fallback) {
    return ((name in ENVIRON) && ENVIRON[name] != "") ? ENVIRON[name] : fallback
}

function init_colors() {
    color["."] = "#f2f2ee"
    color["R"] = "#e23b3b"
    color["G"] = "#2e9d59"
    color["B"] = "#3478d4"
    color["Y"] = "#f2c84b"
    color["C"] = "#34b8ba"
    color["M"] = "#c45ac4"
    color["K"] = "#171717"
    color["W"] = "#ffffff"
}

function bad_request() {
    print "Status: 400 Bad Request"
    print "Content-Type: text/plain; charset=utf-8"
    print ""
    print "bad pixel"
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

function ok() {
    print "Content-Type: text/plain; charset=utf-8"
    print "Cache-Control: no-cache"
    print ""
    print "ok"
}

function redirect_home() {
    print "Status: 302 Found"
    print "Location: /"
    print "Content-Type: text/plain; charset=utf-8"
    print ""
    print "place.awk lives on /"
}

function clear_board(    i) {
    for (i = 1; i <= HEIGHT; i++) delete board[i]
}

function load_board(    n, line) {
    clear_board()
    n = 0
    while ((getline line < BOARD) > 0) {
        board[++n] = line
    }
    close(BOARD)
    return n
}

function valid_board(n,    i) {
    if (n != HEIGHT) return 0
    for (i = 1; i <= HEIGHT; i++) {
        if (length(board[i]) != WIDTH || board[i] !~ /^[.RGBYCMKW]+$/) return 0
    }
    return 1
}

function blank_board(    x, y, line) {
    clear_board()
    line = ""
    for (x = 0; x < WIDTH; x++) line = line "."
    for (y = 1; y <= HEIGHT; y++) board[y] = line
}

function save_board(    y) {
    for (y = 1; y <= HEIGHT; y++) print board[y] > BOARD
    close(BOARD)
}

function ensure_board(    n) {
    n = load_board()
    if (!valid_board(n)) {
        blank_board()
        save_board()
    }
}

function parse_update(qs,    n, i, part, eq, k, v, x, y, c, seen) {
    if (qs == "") return 0

    n = split(qs, part, "&")
    for (i = 1; i <= n; i++) {
        eq = index(part[i], "=")
        k = eq ? substr(part[i], 1, eq - 1) : part[i]
        v = url_decode(eq ? substr(part[i], eq + 1) : "")
        if (k == "x") { x = v; seen = 1 }
        else if (k == "y") { y = v; seen = 1 }
        else if (k == "c") { c = v; seen = 1 }
    }

    if (!seen) return 0
    if (x !~ /^[0-9]+$/ || y !~ /^[0-9]+$/ || c !~ /^[.RGBYCMKW]$/) return -1
    x += 0
    y += 0
    if (x >= WIDTH || y >= HEIGHT) return -1

    update_x = x
    update_y = y
    update_c = c
    return 1
}

function has_param(qs, key, value,    n, i, part, eq, k, v) {
    n = split(qs, part, "&")
    for (i = 1; i <= n; i++) {
        eq = index(part[i], "=")
        k = eq ? substr(part[i], 1, eq - 1) : part[i]
        v = url_decode(eq ? substr(part[i], eq + 1) : "")
        if (k == key && v == value) return 1
    }
    return 0
}

function has_name(qs, key,    n, i, part, eq, k) {
    n = split(qs, part, "&")
    for (i = 1; i <= n; i++) {
        eq = index(part[i], "=")
        k = eq ? substr(part[i], 1, eq - 1) : part[i]
        if (k == key) return 1
    }
    return 0
}

function read_body(    line, body) {
    while ((getline line) > 0) body = body (body == "" ? "" : "\n") line
    return body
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

function update_pixel(x, y, c,    row) {
    row = y + 1
    board[row] = substr(board[row], 1, x) c substr(board[row], x + 2)
    save_board()
}

function svg_root() {
    return "<svg xmlns=\"http://www.w3.org/2000/svg\" id=\"board\" role=\"img\" aria-label=\"place.awk board\" width=\"" WIDTH "\" height=\"" HEIGHT "\" viewBox=\"0 0 " WIDTH " " HEIGHT "\" preserveAspectRatio=\"xMidYMid meet\">"
}

function render_svg(    y, x, c, fill) {
    print svg_root()
    for (y = 1; y <= HEIGHT; y++) {
        for (x = 1; x <= WIDTH; x++) {
            c = substr(board[y], x, 1)
            fill = (c in color) ? color[c] : color["K"]
            printf "<rect class=\"px\" x=\"%d\" y=\"%d\" width=\"1\" height=\"1\" fill=\"%s\" data-x=\"%d\" data-y=\"%d\"></rect>\n", x - 1, y - 1, fill, x - 1, y - 1
        }
    }
    print "</svg>"
}

function render_badge() {
    print "Content-Type: image/svg+xml; charset=utf-8"
    print "Cache-Control: no-cache"
    print ""
    render_svg()
}
