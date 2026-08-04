#!/usr/bin/awk -f

BEGIN {
    method = ENVIRON["REQUEST_METHOD"]
    if (method == "") method = "GET"

    if (method != "GET") {
        method_not_allowed("GET")
        exit
    }

    print "Status: 200 OK"
    print "Content-Type: text/plain; charset=utf-8"
    print "Cache-Control: no-store"
    print ""
    print "if AWKward is up. you should be able to read this. otherwise, it's down!"
}

function method_not_allowed(allow) {
    print "Status: 405 Method Not Allowed"
    print "Allow: " allow
    print "Content-Type: text/plain; charset=utf-8"
    print ""
    print "method not allowed"
}
