# Idiot’s guide

Goal: stand up a fake API so your frontend stops sulking.

## Step 1: make a mock folder

From the repo directory:

```powershell
.\New-Api-Mock.ps1 -Path .\api-mock -OpenFolder
```

That creates a `routes/` directory with example endpoints.

Edit the JSON files. Save. No rituals required.

## Step 2: start the server

```powershell
.\Start-LocalApiMock.ps1 -Path .\api-mock -AutoPort -OpenBrowser
```

It prints a URL.
It also writes a PID file so you can stop it later without guessing.

## Step 3: hit an endpoint

Try:

- `/api/status`
- `/api/forbidden`
- `/api/slow`

If it says 404:
you are serving the wrong folder, or you made a spelling mistake. Yes, that counts.

## Step 4: stop it

```powershell
.\Stop-LocalApiMock.ps1 -Path .\api-mock
```

If the PID file is stale, it gets cleaned up. No drama.

## LAN access

Only if you need it:

```powershell
.\Start-LocalApiMock.ps1 -Path .\api-mock -Bind 0.0.0.0 -AutoPort
```

Firewall might block you. Use the helper:

```powershell
.\Firewall-LocalApiMock.ps1 -Allow -Port 8000
```

Do not bind to 0.0.0.0 and serve your whole user profile. Late night decisions have consequences.
