<#
.SYNOPSIS
    Creates and returns a new Excel Application COM object.
.DESCRIPTION
    Initializes a new instance of the Excel application using COM automation.
    This is the first step in working with Excel files programmatically.

    IMPORTANT: Always use Close-ExcelSession to properly close and dispose
    of the Excel COM object to prevent orphaned Excel processes.
.PARAMETER Visible
    Specifies if the Excel application window should be visible.
    If omitted, Excel runs in the background (hidden).
.OUTPUTS
    [Microsoft.Office.Interop.Excel.Application]
    Returns an Excel Application COM object. Returns $null if an error occurs.
.EXAMPLE
    $excel = New-ExcelSession -Visible
    # Creates a visible Excel application instance
.EXAMPLE
    $excel = New-ExcelSession
    # Creates a hidden Excel application instance for background processing
.NOTES
    Source: Ping-Networks project
    Requires Microsoft Excel to be installed.
    Always pair with Close-ExcelSession for proper cleanup.
#>
function New-ExcelSession {
    [CmdletBinding()]
    param(
        [switch]$Visible
    )

    try {
        $excel = New-Object -ComObject Excel.Application -ErrorAction Stop
        $excel.Visible = $Visible.IsPresent
        return $excel
    }
    catch {
        Write-Error @"
Failed to create Excel COM object.

Possible causes:
  - Microsoft Excel is not installed
  - Excel installation is corrupted
  - COM registration is broken

Solution:
  - Ensure Microsoft Excel is installed
  - Try restarting PowerShell as Administrator
  - If Excel is installed, run: regsvr32 /i:user excel.exe

Error details: $_
"@
        return $null
    }
}
