# windows-local-api-mock-server

A Windows-first local API mock server that gives you endpoints quickly without dragging a framework into your life.
It runs on Python's standard library. PowerShell wraps it so you can start, stop, and install it like it should simply and working..

Author: TABARC-Code  
Plugin URI: https://github.com/TABARC-Code/

## What this repo is

Core scripts

- `New-Api-Mock.ps1`  
  Scaffolds a mock API folder with example routes and response files.

- `Start-LocalApiMock.ps1`  
  Starts the mock server and writes a PID file so you can stop it later.

- `Stop-LocalApiMock.ps1`  
  Stops a server started by this repo using that PID file..

Ops scripts

- `Install-LocalApiMockTask.ps1`  
  Installs or removes a Scheduled Task, to start the mock at logon.

- `Firewall-LocalApiMock.ps1`  
  Optional firewall rule helper for LAN access when binding to `0.0.0.0`.

Server code

- `server/mock_server.py`  
  A tiny HTTP server that maps URL paths to files and can return custom status codes.

## Requirements

- Python 3
- `python` on PATH

Check:

```powershell
python --version
```

## Quick start

Create a scaffold:

```powershell
.\New-Api-Mock.ps1 -Path .\api-mock -OpenFolder
```

Start it:

```powershell
.\Start-LocalApiMock.ps1 -Path .\api-mock -AutoPort -OpenBrowser
```

Stop it:

```powershell
.\Stop-LocalApiMock.ps1 -Path .\api-mock
```

## How routing works

The server serves files from a `routes/` folder inside your mock root.

A request to:

`GET /api/status`

maps to:

`routes/api/status.json`

If you want a non-200 status code, name the file with a suffix:

`routes/api/forbidden__403.json`

That will return HTTP 403 with the JSON body inside the file.

Supported extensions: `.json`, `.txt`, `.html`  
Default content type is chosen by extension.

There is no templating. No database. No cleverness. If you want cleverness, that's a different repo and it will end badly.

## LAN access (optional)

If you want other devices on your network to hit the mock:

```powershell
.\Start-LocalApiMock.ps1 -Path .\api-mock -Bind 0.0.0.0 -AutoPort
```

You may need a firewall rule (Private profile):

```powershell
.\Firewall-LocalApiMock.ps1 -Allow -Port 8000
```

Read `docs/SECURITY-NOTES.md` first.

## Configuration

Use `-Config` to load a JSON config.
Precedence is:

defaults < config file < explicit command line parameters

Example: `config.example.json`

## Licence

MIT.
