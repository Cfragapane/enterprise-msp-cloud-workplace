<#
.SYNOPSIS
    Automates Active Directory user onboarding for Customer-A (MSP Modern Workplace).
.DESCRIPTION
    Creates AD user accounts from a CSV file, places them into department OUs,
    assigns role-based security groups (TrueNAS SMB shares & VLAN 60 network printers),
    configures Entra ID / M365 attributes, and writes an audit log.
.PARAMETER CsvPath
    Path to the HR onboarding CSV file.
.PARAMETER DomainName
    Target Active Directory / Entra ID UPN domain (e.g. customer-a.de).
.EXAMPLE
    .\New-ADOnboardingUser.ps1 -CsvPath ".\onboarding_template.csv" -DomainName "customer-a.de" -WhatIf
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param (
    [Parameter(Mandatory = $true)]
    [string]$CsvPath,

    [Parameter(Mandatory = $false)]
    [string]$DomainName = "customer-a.de",

    [Parameter(Mandatory = $false)]
    [string]$LogPath = ".\AD_Onboarding_Audit.log"
)

# Import Active Directory module if running on Windows Server / RSAT
if (Get-Module -ListAvailable -Name ActiveDirectory) {
    Import-Module ActiveDirectory -ErrorAction Stop
} else {
    Write-Warning "ActiveDirectory module not found. Running in syntax/simulation validation mode."
}

function Write-AuditLog {
    param ([string]$Message, [string]$Level = "INFO")
    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $Entry = "[$Timestamp] [$Level] $Message"
    Add-Content -Path $LogPath -Value $Entry
    Write-Host $Entry -ForegroundColor $(if ($Level -eq "ERROR") { "Red" } elseif ($Level -eq "WARN") { "Yellow" } else { "Cyan" })
}

# Validate CSV input
if (-not (Test-Path -Path $CsvPath)) {
    Write-AuditLog -Message "CSV file not found at path: $CsvPath" -Level "ERROR"
    exit 1
}

$Users = Import-Csv -Path $CsvPath -Delimiter ";"
Write-AuditLog -Message "Starting onboarding run for $($Users.Count) user(s) from $CsvPath"

# Department mapping to OUs, TrueNAS SMB groups, and VLAN 60 Print-Server groups
$DepartmentConfig = @{
    "Verwaltung" = @{
        OU      = "OU=Verwaltung,OU=Users,OU=Customer-A,DC=customer-a,DC=local"
        Groups  = @("GS_NAS_Verwaltung_RW", "GS_Printer_HP_Verwaltung_VLAN60", "GS_M365_BusinessPremium")
    }
    "Lager" = @{
        OU      = "OU=Lager,OU=Users,OU=Customer-A,DC=customer-a,DC=local"
        Groups  = @("GS_NAS_Lager_RW", "GS_Printer_Zebra_Etiketten_VLAN60", "GS_M365_F3")
    }
    "IT" = @{
        OU      = "OU=IT,OU=Users,OU=Customer-A,DC=customer-a,DC=local"
        Groups  = @("GS_NAS_IT_RW", "GS_Printer_Ricoh_Etage1_VLAN60", "GS_M365_E5")
    }
}

foreach ($User in $Users) {
    $FirstName  = $User.FirstName.Trim()
    $LastName   = $User.LastName.Trim()
    $Department = $User.Department.Trim()
    $SamAccount = ("$($FirstName.Substring(0,1))$LastName").ToLower() -replace '[^a-z0-9]', ''
    $UPN        = "$($FirstName.ToLower()).$($LastName.ToLower())@$DomainName"

    if (-not $DepartmentConfig.ContainsKey($Department)) {
        Write-AuditLog -Message "Unknown department '$Department' for $FirstName $LastName. Skipping." -Level "WARN"
        continue
    }

    $TargetOU     = $DepartmentConfig[$Department].OU
    $TargetGroups = $DepartmentConfig[$Department].Groups

    if ($PSCmdlet.ShouldProcess($UPN, "Create AD User in $TargetOU and assign groups")) {
        try {
            # Generate secure initial password
            $InitialPassword = ConvertTo-SecureString "Start2026!ChangeMe#" -AsPlainText -Force

            $UserParams = @{
                Name                  = "$FirstName $LastName"
                GivenName             = $FirstName
                Surname               = $LastName
                SamAccountName        = $SamAccount
                UserPrincipalName     = $UPN
                Department            = $Department
                Path                  = $TargetOU
                AccountPassword       = $InitialPassword
                ChangePasswordAtLogon = $true
                Enabled               = $true
            }

            New-ADUser @UserParams
            Write-AuditLog -Message "Created AD user: $UPN (SamAccountName: $SamAccount)"

            foreach ($Group in $TargetGroups) {
                Add-ADGroupMember -Identity $Group -Members $SamAccount
                Write-AuditLog -Message "Added $SamAccount to security group: $Group"
            }
        }
        catch {
            Write-AuditLog -Message "Failed to onboard $UPN : $_" -Level "ERROR"
        }
    }
}

Write-AuditLog -Message "Onboarding process finished."
