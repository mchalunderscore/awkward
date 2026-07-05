# AWKward

A tiny CGI site written in POSIX AWK.

It serves three small things:

- `increment.awk`: an embeddable 88x31 increment badge.
- `place.awk`: a shared 88x31 pixel board.
- `guestbook.awk`: a tiny append-only guestbook.

## Run

```sh
./serve.sh
```

Open:

```text
http://localhost:8000/
```

Use another port:

```sh
PORT=9000 ./serve.sh
```

## Test

```sh
./test.sh
```

## Deploy Behind Caddy

Run the CGI server:

```sh
cd /srv/awkward
PORT=9000 ./serve.sh
```

Caddy:

```caddyfile
awkward.example.com {
	reverse_proxy 127.0.0.1:9000
}
```

## Data

Runtime data is stored in:

- `counts/`
- `place/`
- `guestbook/`

These directories should be writable by the user running the CGI server.
