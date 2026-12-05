#Requires -RunAsAdministrator
<#
.SYNOPSIS
  Mitigate Windows Explorer handle/memory leaks common with cloud overlays + shell injectors.

  - Launch folder windows in a separate process (isolates leaks from desktop shell)
  - Block MEGA + IDM icon-overlay shell extensions (high churn with large media trees / M: mounts)
  - Optional: leave StartAllBack / Google Drive / AV intact

  Re-run safely (idempotent). Does not stop rclone/Jellyfin.
#>
$ErrorActionPreference = 'Stop'
$LogDir = 'C:\Users\c\Scripts\ExplorerGuard'
$Log = Join-Path $LogDir 'patch.log'

function Write-Log([string]$msg) {
    $line = "[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    Add-Content -Path $Log -Value $line
    Write-Host $line
}

Write-Log '=== Apply Explorer leak patch ==='

# 1) Folder windows in separate process — desktop/taskbar survives folder-window leaks
$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
if (-not (Test-Path $adv)) { New-Item -Path $adv -Force | Out-Null }
New-ItemProperty -Path $adv -Name 'SeparateProcess' -PropertyType DWord -Value 1 -Force | Out-Null
Write-Log 'Set SeparateProcess=1 (folder windows isolated from shell)'

# 2) Reduce remote-folder thrash (rclone/network mounts still work; less recursive notify storm)
$exp = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'
New-ItemProperty -Path $exp -Name 'NoRemoteRecursiveEvents' -PropertyType DWord -Value 1 -Force | Out-Null
Write-Log 'Set NoRemoteRecursiveEvents=1'

# 3) Block high-churn icon overlays via Shell Extensions\Blocked (clean Microsoft mechanism)
#    MEGA (4) + IDM (1). Google Drive / Bitdefender left alone.
$blockedKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'
if (-not (Test-Path $blockedKey)) { New-Item -Path $blockedKey -Force | Out-Null }

$toBlock = [ordered]@{
    '{0596C850-7BDD-4C9D-AFDF-873BE6890635}' = 'MEGA overlay NotFound'
    '{056D528D-CE28-4194-9BA3-BA2E9197FF8C}' = 'MEGA overlay Pending'
    '{05B38830-F4E9-4329-978B-1DD28605D202}' = 'MEGA overlay Synced'
    '{0596C850-7BDD-4C9D-AFDF-873BE6890637}' = 'MEGA overlay Syncing'
    '{CDC95B92-E27C-4745-A8C5-64A52A78855D}' = 'IDM Shell Extension overlay'
}

foreach ($clsid in $toBlock.Keys) {
    New-ItemProperty -Path $blockedKey -Name $clsid -PropertyType String -Value $toBlock[$clsid] -Force | Out-Null
    Write-Log ("Blocked shell ext {0} ({1})" -f $clsid, $toBlock[$clsid])
}

# 4) Ensure desktop shell auto-restarts if it dies
$wer = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'
# AutoRestartShell is usually already 1; enforce
New-ItemProperty -Path $wer -Name 'AutoRestartShell' -PropertyType DWord -Value 1 -Force | Out-Null
Write-Log 'Ensured AutoRestartShell=1'

Write-Log 'Patch applied. Restarting Explorer to load shell-extension block list...'
Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
Start-Sleep -Seconds 2
if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) {
    Start-Process explorer
}
Start-Sleep -Seconds 2
$p = Get-Process explorer -ErrorAction SilentlyContinue | Select-Object -First 1
if ($p) {
    Write-Log ("Explorer restarted PID={0} Handles={1} WS_MB={2:N0}" -f $p.Id, $p.Handles, ($p.WS/1MB))
} else {
    Write-Log 'WARNING: explorer did not come back; start it from Task Manager if needed.'
}

Write-Log 'Done. Use Undo-ExplorerLeakPatch.ps1 to reverse. ExplorerGuard task watches for relapse.'
