# Security notes

This is a local development server. Treat it like one.

## Default is safe

Binding to `127.0.0.1` means only your machine can access it.
That is the default for a reason.

## Binding to 0.0.0.0 exposes your mock

If you bind to `0.0.0.0`, anything on your network can connect.
Only serve a dedicated mock folder.
Do not serve your home directory.
Do not serve directories containing secrets, tokens, or random downloads.

## Directory listing

This server does not provide a directory listing. It serves explicit route files.
Still: do not rely on that as a safety feature. Serve only what you can afford to leak.
