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

ExplorerGuard has its own repository: https://github.com/ccpc-64l7/ExplorerGuard
