# PowerShellFunctions.psm1
# Master module that loads all functions from the library
#
# Usage: Import-Module "C:\Path\To\PowerShell-Functions\PowerShellFunctions.psm1"

$ErrorActionPreference = 'Stop'

# Get all .ps1 files in subdirectories
$functionFiles = Get-ChildItem -Path $PSScriptRoot -Recurse -Filter "*.ps1" -File

$loadedCount = 0
$failedFiles = @()

foreach ($file in $functionFiles) {
    try {
        . $file.FullName
        $loadedCount++
    }
    catch {
        $failedFiles += $file.Name
        Write-Warning "Failed to load: $($file.Name) - $($_.Exception.Message)"
    }
}

Write-Verbose "Loaded $loadedCount functions from PowerShell Function Library"

if ($failedFiles.Count -gt 0) {
    Write-Warning "Failed to load $($failedFiles.Count) files: $($failedFiles -join ', ')"
}

# Export all functions
$functions = @(
    # Network-IP-Utilities
    'ConvertFrom-CIDR',
    'Get-UsableHosts',
    'Get-IPRange',
    'ConvertFrom-NetworkInput',

    # Network-Testing
    'Invoke-HostPing',
    'Test-HostConnectivity',
    'Test-HostnameValid',
    'Test-RemoteConnection',

    # Excel-COM-Operations
    'New-ExcelSession',
    'Close-ExcelSession',
    'Get-ExcelWorkbook',
    'Read-ExcelSheet',
    'Write-ExcelSheet',
    'Close-ExcelWorkbook',

    # Report-Generation
    'Export-HtmlReport',
    'Export-JsonReport',
    'Export-XmlReport',
    'Export-CsvReport',

    # Email-Notifications
    'Send-EmailNotification',

    # Database-Operations
    'Test-DatabaseConnection',
    'Initialize-DatabaseSchema',
    'Export-DatabaseResults',

    # System-Administration
    'Test-Administrator',
    'Test-PendingReboot',
    'Test-BitLockerCapability',
    'Suspend-BitLockerProtection',

    # Logging-Display
    'Write-Log',
    'New-LogFile',
    'Show-Progress',

    # Custom Default Installers
    'Install-MsiPackage',
    'Install-ExePackage',
    'Install-MsixPackage',
    'Install-Package'
)

Export-ModuleMember -Function $functions
