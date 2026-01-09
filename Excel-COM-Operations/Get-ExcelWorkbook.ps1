<#
.SYNOPSIS
    Opens an existing Excel workbook or creates a new one.
.DESCRIPTION
    Takes an Excel Application COM object and a file path. If the file exists,
    it opens the workbook. Otherwise, it creates a new workbook that can be
    saved to that path later.
.PARAMETER Path
    The full path to the Excel workbook to open or create.
.PARAMETER Excel
    The Excel Application COM object (from New-ExcelSession).
.OUTPUTS
    [Microsoft.Office.Interop.Excel.Workbook]
    Returns an Excel Workbook COM object. Returns $null if an error occurs.
.EXAMPLE
    $excel = New-ExcelSession
    $workbook = Get-ExcelWorkbook -Path "C:\Data\MyWorkbook.xlsx" -Excel $excel
    # Opens MyWorkbook.xlsx if it exists, otherwise creates a new one
.EXAMPLE
    $workbook = Get-ExcelWorkbook -Path $inputFile -Excel $excel
    if ($workbook) {
        # Process the workbook
    }
.NOTES
    Source: Ping-Networks project
    Converts relative paths to absolute paths automatically.
#>
function Get-ExcelWorkbook {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,

        [Parameter(Mandatory = $true)]
        $Excel
    )

    $workbook = $null
    try {
        # Ensure an absolute path is used for Excel COM object
        $absolutePath = [System.IO.Path]::GetFullPath($Path)

        if (Test-Path $absolutePath) {
            $workbook = $Excel.Workbooks.Open($absolutePath)
        } else {
            $workbook = $Excel.Workbooks.Add()
        }
        return $workbook
    }
    catch {
        Write-Error "Failed to open or create Excel workbook at '$Path'. Ensure the file is not open in another program and you have write permissions. Error: $_"
        if ($workbook) {
            [System.Runtime.InteropServices.Marshal]::FinalReleaseComObject($workbook) | Out-Null
        }
        return $null
    }
}
