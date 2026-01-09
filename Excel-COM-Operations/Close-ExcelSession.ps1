<#
.SYNOPSIS
    Quits an Excel Application COM object and releases its resources.
.DESCRIPTION
    Properly closes an Excel application instance and ensures that its
    COM objects are released from memory, preventing lingering Excel processes.

    IMPORTANT: Always call this function when done with Excel operations
    to prevent orphaned EXCEL.EXE processes in Task Manager.
.PARAMETER Excel
    The Excel Application COM object to close.
.EXAMPLE
    $excel = New-ExcelSession
    # ... do work ...
    Close-ExcelSession -Excel $excel
.EXAMPLE
    try {
        $excel = New-ExcelSession
        # ... do work ...
    }
    finally {
        if ($excel) { Close-ExcelSession -Excel $excel }
    }
.NOTES
    Source: Ping-Networks project
    Uses FinalReleaseComObject and garbage collection for proper cleanup.
#>
function Close-ExcelSession {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        $Excel
    )

    try {
        $Excel.Quit()
    }
    catch {
        Write-Error "Failed to quit Excel session: $_"
    }
    finally {
        [System.Runtime.InteropServices.Marshal]::FinalReleaseComObject($Excel) | Out-Null
        [GC]::Collect()
        [GC]::WaitForPendingFinalizers()
    }
}
