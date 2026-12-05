#Requires -RunAsAdministrator
$ErrorActionPreference = 'Stop'
$Log = 'C:\Users\c\Scripts\ExplorerGuard\patch.log'
function Write-Log([string]$msg) {
    $line = "[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg
    Add-Content -Path $Log -Value $line
    Write-Host $line
}

Write-Log '=== Undo Explorer leak patch ==='

$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
Set-ItemProperty -Path $adv -Name 'SeparateProcess' -Value 0 -ErrorAction SilentlyContinue
Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer' -Name 'NoRemoteRecursiveEvents' -ErrorAction SilentlyContinue

$blockedKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Shell Extensions\Blocked'
$clsids = @(
    '{0596C850-7BDD-4C9D-AFDF-873BE6890635}',
    '{056D528D-CE28-4194-9BA3-BA2E9197FF8C}',
    '{05B38830-F4E9-4329-978B-1DD28605D202}',
    '{0596C850-7BDD-4C9D-AFDF-873BE6890637}',
    '{CDC95B92-E27C-4745-A8C5-64A52A78855D}'
)
foreach ($c in $clsids) {
    Remove-ItemProperty -Path $blockedKey -Name $c -ErrorAction SilentlyContinue
    Write-Log "Unblocked $c"
}

Write-Log 'Undo complete. Restart Explorer (or sign out) for overlays to return.'
