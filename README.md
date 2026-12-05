# CCPC Repair scripts

Shop scripts hosted for [CCPC Repair](https://ccpcrepair.com/scripts.html). Each folder is one tool, with what it does and how to run it.

[deGDID](https://github.com/ccpc-64l7/degdid) is the bench tool for unmanaged Windows. It has its own repository. The loader customers run stays at https://degdid.ccpcrepair.com/r

Do not commit customer dumps, real device IDs, history files, or logs.

## Clear-PowerShellHistory

Clears saved PowerShell command history on the PC where it runs.

- Turns PSReadLine history saving off for the current session (`SaveNothing`).
- Runs `Clear-History`.
- Deletes `*history.txt` under both Windows PowerShell and PowerShell 7 PSReadLine folders in `%APPDATA%`.
- Shows a message box with how many history files it removed.

Run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Clear-PowerShellHistory\Clear-PowerShellHistory.ps1
```

## ExplorerGuard

Stops Windows Explorer from taking the desktop down when a folder window leaks handles or memory. Three scripts, meant to stay together.

`ExplorerGuard.ps1` is the watchdog. Run it every few minutes from Task Scheduler. It restarts Explorer when the busiest `explorer.exe` is over 80,000 handles or over 2.5 GB of working set. It will not restart again for 5 minutes unless you pass `-Force`. It does not stop rclone, Docker, Jellyfin, or qBittorrent. It writes `guard.log` next to the script.

`Apply-ExplorerLeakPatch.ps1` needs an administrator PowerShell. It is safe to run more than once. It:

- Turns on `SeparateProcess`, so a folder window leak stays out of the desktop shell.
- Sets `NoRemoteRecursiveEvents` so network folders notify less aggressively. Mounts still work.
- Blocks the MEGA icon-overlay shell extensions and the Internet Download Manager overlay. Google Drive and Bitdefender are left alone.
- Makes sure `AutoRestartShell` is on, then restarts Explorer so the block list loads.

`Undo-ExplorerLeakPatch.ps1` needs an administrator PowerShell. It turns `SeparateProcess` back off, removes `NoRemoteRecursiveEvents`, and removes those same shell-extension blocks.
