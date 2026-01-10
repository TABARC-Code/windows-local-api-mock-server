# Routes

The server maps URL paths to files under `routes/`.

Rule:
- `/path/to/thing` -> `routes/path/to/thing.json` (or `.txt`, `.html`)

Status codes:
- suffix a filename with `__<code>` before the extension.

Examples:

- `GET /api/status` -> `routes/api/status.json` returns 200
- `GET /api/forbidden` -> `routes/api/forbidden__403.json` returns 403
- `GET /api/teapot` -> `routes/api/teapot__418.txt` returns 418

Query strings are ignored for routing.
The body is whatever is in the file.
