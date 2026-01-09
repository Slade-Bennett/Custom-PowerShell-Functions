# PowerShell Function Library

A collection of reusable PowerShell functions extracted from the Ping-Networks and BitlockerScript projects. Use these as "puzzle pieces" to build new scripts quickly.

## Quick Start

```powershell
# Dot-source a function to use it
. "C:\Path\To\PowerShell-Functions\Network-IP-Utilities\Get-UsableHosts.ps1"

# Now use the function
$hosts = Get-UsableHosts -IP "192.168.1.0" -SubnetMask "255.255.255.0"
```

## Function Categories

### Network-IP-Utilities
Functions for IP address and subnet calculations.

| Function | Description |
|----------|-------------|
| `ConvertFrom-CIDR` | Converts CIDR prefix (e.g., 24) to subnet mask (255.255.255.0) |
| `Get-UsableHosts` | Returns all usable host IPs in a subnet |
| `Get-IPRange` | Generates all IPs between start and end addresses |
| `ConvertFrom-NetworkInput` | Parses CIDR, IP ranges, or network objects into standard format |

### Network-Testing
Functions for testing network connectivity.

| Function | Description |
|----------|-------------|
| `Invoke-HostPing` | High-performance parallel ping using runspaces |
| `Test-HostConnectivity` | Simple ping test (wrapper around Test-Connection) |
| `Test-HostnameValid` | Validates hostname via DNS resolution |
| `Test-RemoteConnection` | Tests WinRM/PowerShell remoting availability |

### Excel-COM-Operations
Functions for reading/writing Excel files via COM automation.

| Function | Description |
|----------|-------------|
| `New-ExcelSession` | Creates Excel COM application object |
| `Close-ExcelSession` | Properly closes Excel and releases COM objects |
| `Get-ExcelWorkbook` | Opens existing or creates new workbook |
| `Read-ExcelSheet` | Reads worksheet data to PSCustomObjects |
| `Write-ExcelSheet` | Writes PSCustomObjects to worksheet with formatting |
| `Close-ExcelWorkbook` | Saves and closes workbook |

### Report-Generation
Functions for creating various report formats.

| Function | Description |
|----------|-------------|
| `Export-HtmlReport` | Creates interactive HTML report with charts |
| `Export-JsonReport` | Exports data to structured JSON |
| `Export-XmlReport` | Exports data to XML format |
| `Export-CsvReport` | Simple CSV export wrapper |

### Email-Notifications
Functions for sending email notifications.

| Function | Description |
|----------|-------------|
| `Send-EmailNotification` | Sends SMTP email with attachments support |

### Database-Operations
Functions for SQL Server database operations.

| Function | Description |
|----------|-------------|
| `Test-DatabaseConnection` | Tests database connectivity |
| `Initialize-DatabaseSchema` | Creates required database tables |
| `Export-DatabaseResults` | Exports results to SQL Server |

### System-Administration
Functions for system administration tasks.

| Function | Description |
|----------|-------------|
| `Test-Administrator` | Checks if running with admin privileges |
| `Test-PendingReboot` | Checks for pending Windows reboot |
| `Test-BitLockerCapability` | Checks if BitLocker is available |
| `Suspend-BitLockerProtection` | Suspends BitLocker for N reboots |

### Logging-Display
Functions for logging and progress display.

| Function | Description |
|----------|-------------|
| `Write-Log` | Writes timestamped messages to log file and console |
| `New-LogFile` | Creates new timestamped log file |
| `Show-Progress` | Progress bar with ETA calculation |

## Usage Examples

### Example 1: Network Scan Script
```powershell
# Load required functions
. ".\Network-IP-Utilities\Get-UsableHosts.ps1"
. ".\Network-IP-Utilities\ConvertFrom-CIDR.ps1"
. ".\Network-Testing\Invoke-HostPing.ps1"
. ".\Report-Generation\Export-HtmlReport.ps1"

# Get hosts in subnet
$subnetMask = ConvertFrom-CIDR -CIDR 24
$hosts = Get-UsableHosts -IP "192.168.1.0" -SubnetMask $subnetMask

# Ping all hosts
$results = Invoke-HostPing -Hosts $hosts -Throttle 50

# Generate report
Export-HtmlReport -Results $results -OutputPath "C:\Reports\scan.html"
```

### Example 2: Excel Data Processing
```powershell
# Load Excel functions
. ".\Excel-COM-Operations\New-ExcelSession.ps1"
. ".\Excel-COM-Operations\Get-ExcelWorkbook.ps1"
. ".\Excel-COM-Operations\Read-ExcelSheet.ps1"
. ".\Excel-COM-Operations\Write-ExcelSheet.ps1"
. ".\Excel-COM-Operations\Close-ExcelWorkbook.ps1"
. ".\Excel-COM-Operations\Close-ExcelSession.ps1"

try {
    $excel = New-ExcelSession
    $workbook = Get-ExcelWorkbook -Path "C:\Data\input.xlsx" -Excel $excel
    $data = Read-ExcelSheet -Workbook $workbook -SheetIndex 1

    # Process data...
    $processedData = $data | Where-Object { $_.Status -eq "Active" }

    # Write results
    Write-ExcelSheet -Workbook $workbook -Data $processedData -WorksheetName "Filtered"
    Close-ExcelWorkbook -Workbook $workbook -Path "C:\Data\output.xlsx"
}
finally {
    if ($excel) { Close-ExcelSession -Excel $excel }
}
```

### Example 3: Admin Script with Logging
```powershell
# Load functions
. ".\System-Administration\Test-Administrator.ps1"
. ".\Logging-Display\New-LogFile.ps1"
. ".\Logging-Display\Write-Log.ps1"

# Check admin rights
if (-not (Test-Administrator)) {
    Write-Error "This script requires administrator privileges"
    exit 1
}

# Initialize logging
$script:LogFile = New-LogFile -Prefix "AdminScript" -LogDirectory "C:\Logs"

Write-Log -Message "Script started" -Level Info
Write-Log -Message "Performing operation..." -Level Info

# ... do work ...

Write-Log -Message "Script completed successfully" -Level Success
```

## Creating a Module

To use all functions as a module, create a `.psm1` file:

```powershell
# PowerShellFunctions.psm1
$functionPaths = Get-ChildItem -Path $PSScriptRoot -Recurse -Filter "*.ps1"
foreach ($path in $functionPaths) {
    . $path.FullName
}
```

Then import with:
```powershell
Import-Module "C:\Path\To\PowerShell-Functions\PowerShellFunctions.psm1"
```

## Requirements

- **PowerShell 5.0+** (Windows PowerShell or PowerShell 7+ on Windows)
- **Microsoft Excel** (for Excel-COM-Operations functions)
- **SQL Server** (for Database-Operations functions)
- **Administrator privileges** (for System-Administration functions)
- **WinRM enabled** (for remote computer functions)

## Source Projects

These functions were extracted from:
- **Ping-Networks** - Network scanning and monitoring tool
- **BitlockerScript** - BitLocker management automation
