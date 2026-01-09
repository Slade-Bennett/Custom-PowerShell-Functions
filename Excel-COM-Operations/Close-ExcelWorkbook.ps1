<#
.SYNOPSIS
    Saves and closes an Excel workbook.
.DESCRIPTION
    Saves the specified Excel workbook to a given path and then closes it.
    Also releases the workbook's COM object to prevent memory leaks.
.PARAMETER Workbook
    The Excel Workbook COM object to save and close.
.PARAMETER Path
    The full path where the workbook should be saved.
.EXAMPLE
    Close-ExcelWorkbook -Workbook $workbook -Path "C:\Results\Output.xlsx"
    # Saves the workbook and closes it
.EXAMPLE
    try {
        # ... work with workbook ...
    }
    finally {
        Close-ExcelWorkbook -Workbook $workbook -Path $outputPath
        Close-ExcelSession -Excel $excel
    }
.NOTES
    Source: Ping-Networks project
    Always call this before Close-ExcelSession for proper cleanup.
#>
function Close-ExcelWorkbook {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        $Workbook,

        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    try {
        $Workbook.SaveAs($Path)
        $Workbook.Close()
    }
    catch {
        Write-Error "Failed to close workbook: $_"
    }
    finally {
        [System.Runtime.InteropServices.Marshal]::FinalReleaseComObject($Workbook) | Out-Null
    }
}
