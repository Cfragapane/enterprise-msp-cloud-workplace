<#
.SYNOPSIS
    Generates an automated MSP infrastructure health & backup audit report for Customer-A.
.DESCRIPTION
    Checks reachability and service status across the 6-VLAN MSP architecture:
    - VLAN 20 (Shared-MSP): Veeam Backup Server & MinIO S3 Storage
    - VLAN 30 (Customer-A): Active Directory DC & Windows Print Server
    - VLAN 50 (Storage-SAN): TrueNAS SCALE (iSCSI SAN / SMB NAS)
    - VLAN 60 (Printers-IoT): Isolated Network Printers (IPP/RAW)
    Outputs a structured status report (CSV/Console) for monthly customer reporting.
.EXAMPLE
    .\Get-MSPInfrastructureAudit.ps1 -CustomerName "Customer-A" -ExportCsvPath ".\MSP_Audit_Report.csv"
#>

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [string]$CustomerName = "Customer-A",

    [Parameter(Mandatory = $false)]
    [string]$ExportCsvPath = ".\MSP_Audit_Report_$(Get-Date -Format 'yyyyMMdd').csv"
)

# Define critical infrastructure endpoints across VLANs
$Targets = @(
    @{ Name = "OPNsense-Firewall";      IP = "10.10.10.1";  Port = 443;  VLAN = "VLAN 10 (Management)" }
    @{ Name = "Veeam-Backup-Server";    IP = "10.10.20.10"; Port = 9392; VLAN = "VLAN 20 (Shared-MSP)" }
    @{ Name = "MinIO-S3-Immutable";     IP = "10.10.20.20"; Port = 9000; VLAN = "VLAN 20 (Shared-MSP)" }
    @{ Name = "AD-Domain-Controller";   IP = "10.10.30.10"; Port = 389;  VLAN = "VLAN 30 (Customer-A)" }
    @{ Name = "TrueNAS-SAN-Storage";    IP = "10.10.50.10"; Port = 3260; VLAN = "VLAN 50 (Storage-SAN)" }
    @{ Name = "Printer-HP-Verwaltung";  IP = "10.10.60.11"; Port = 9100; VLAN = "VLAN 60 (Printers-IoT)" }
    @{ Name = "Printer-Zebra-Lager";    IP = "10.10.60.12"; Port = 9100; VLAN = "VLAN 60 (Printers-IoT)" }
)

$AuditResults = @()
Write-Host "=== Starting MSP Infrastructure Audit for $CustomerName ===" -ForegroundColor Cyan

foreach ($Target in $Targets) {
    $TcpCheck = Test-NetConnection -ComputerName $Target.IP -Port $Target.Port -WarningAction SilentlyContinue
    $Status   = if ($TcpCheck.TcpTestSucceeded) { "HEALTHY" } else { "UNREACHABLE / CHECK REQUIRED" }

    $ResultObj = [PSCustomObject]@{
        Timestamp    = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        Customer     = $CustomerName
        HostName     = $Target.Name
        VLAN         = $Target.VLAN
        IPAddress    = $Target.IP
        CheckedPort  = $Target.Port
        HealthStatus = $Status
    }

    $AuditResults += $ResultObj

    $Color = if ($Status -eq "HEALTHY") { "Green" } else { "Red" }
    Write-Host ("[{0}] {1,-22} ({2,-12} : {3}) -> {4}" -f $ResultObj.VLAN, $ResultObj.HostName, $ResultObj.IPAddress, $ResultObj.CheckedPort, $Status) -ForegroundColor $Color
}

# Export report to CSV for ITSM / Customer documentation
$AuditResults | Export-Csv -Path $ExportCsvPath -NoTypeInformation -Delimiter ";" -Encoding UTF8
Write-Host "`nAudit report exported successfully to: $ExportCsvPath" -ForegroundColor Yellow
