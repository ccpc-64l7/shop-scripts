# Clears persistent PowerShell command history (PSReadLine) for Windows PowerShell and PowerShell 7.
$ErrorActionPreference = 'SilentlyContinue'

if (Get-Module -ListAvailable -Name PSReadLine) {
    Import-Module PSReadLine
    Set-PSReadLineOption -HistorySaveStyle SaveNothing
}

Clear-History

$dirs = @(
    (Join-Path $env:APPDATA 'Microsoft\Windows\PowerShell\PSReadLine'),
    (Join-Path $env:APPDATA 'Microsoft\PowerShell\PSReadLine')
)

$removed = 0
foreach ($dir in $dirs) {
    if (-not (Test-Path -LiteralPath $dir)) { continue }
    Get-ChildItem -LiteralPath $dir -Filter '*history.txt' -File | ForEach-Object {
        Remove-Item -LiteralPath $_.FullName -Force
        $removed++
    }
}

Add-Type -AssemblyName System.Windows.Forms
if ($removed -gt 0) {
    $msg = "Cleared $removed PowerShell history file(s)."
} else {
    $msg = 'PowerShell history was already empty.'
}
[System.Windows.Forms.MessageBox]::Show($msg, 'Clear PowerShell History') | Out-Null
