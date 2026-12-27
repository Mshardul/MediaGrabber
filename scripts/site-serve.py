"""Serves the built site on this Mac, telling the browser to keep no copy."""

import functools
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

PORT = 8000


class FreshHandler(SimpleHTTPRequestHandler):
    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


def main():
    folder = Path(__file__).resolve().parent.parent / "build" / "site"
    handler = functools.partial(FreshHandler, directory=str(folder))
    print(f"http://127.0.0.1:{PORT}/")
    try:
        with ThreadingHTTPServer(("127.0.0.1", PORT), handler) as server:
            server.serve_forever()
    except OSError as error:
        print(f"the site could not be served: {error}", file=sys.stderr)
        return 1
    except KeyboardInterrupt:
        return 0


if __name__ == "__main__":
    sys.exit(main())
