<#
.SYNOPSIS
    Performs timestamped SQL database backups for Customer-A and enforces a retention policy.
.DESCRIPTION
    Creates compressed SQL Server backups to the TrueNAS SMB backup share (VLAN 50)
    and removes backup archives older than the configured retention period (e.g. 14 days).
#>

[CmdletBinding()]
param (
    [string]$SqlInstance   = "SQL-CUSTA-01.customer-a.local",
    [string]$DatabaseName  = "ERP_CustomerA_Prod",
    [string]$BackupDir     = "\\10.10.50.10\SQL_Backups\CustomerA",
    [int]$RetentionDays    = 14
)

$Timestamp  = Get-Date -Format "yyyyMMdd_HHmmss"
$BackupFile = Join-Path -Path $BackupDir -ChildPath "$($DatabaseName)_$($Timestamp).bak"

try {
    if (-not (Test-Path -Path $BackupDir)) {
        New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
    }

    Write-Host "[$(Get-Date -Format 'u')] Starting SQL backup for '$DatabaseName' -> $BackupFile" -ForegroundColor Cyan

    # Execute SQL backup (requires SqlServer module on Windows host)
    Backup-SqlDatabase -ServerInstance $SqlInstance `
                       -Database $DatabaseName `
                       -BackupFile $BackupFile `
                       -CompressionOption On `
                       -ErrorAction Stop

    Write-Host "[$(Get-Date -Format 'u')] Backup completed successfully." -ForegroundColor Green

    # Enforce Retention Policy
    $CutoffDate = (Get-Date).AddDays(-$RetentionDays)
    $OldBackups = Get-ChildItem -Path $BackupDir -Filter "$($DatabaseName)_*.bak" |
                  Where-Object { $_.LastWriteTime -lt $CutoffDate }

    foreach ($File in $OldBackups) {
        Remove-Item -Path $File.FullName -Force
        Write-Host "[$(Get-Date -Format 'u')] Retention cleanup: Deleted expired backup $($File.Name)" -ForegroundColor Yellow
    }
}
catch {
    Write-Error "SQL Backup failed for $DatabaseName : $_"
    exit 1
}
