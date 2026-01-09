<#
.SYNOPSIS
    Reads data from a specified worksheet in an Excel workbook.
.DESCRIPTION
    Reads data from a specific sheet within an Excel workbook, starting from
    the second row (assuming the first row contains headers). Returns the data
    as an array of PSCustomObjects, where property names are derived from the
    header row.
.PARAMETER Workbook
    The Excel Workbook COM object to read from.
.PARAMETER SheetIndex
    The 1-based index of the worksheet to read. Defaults to 1 (the first sheet).
.OUTPUTS
    [PSCustomObject[]]
    Returns an array of PSCustomObjects representing the data in the sheet.
    Returns $null if an error occurs or no data is found (excluding headers).
.EXAMPLE
    $excel = New-ExcelSession
    $workbook = Get-ExcelWorkbook -Path "C:\Data\Networks.xlsx" -Excel $excel
    $data = Read-ExcelSheet -Workbook $workbook -SheetIndex 1
    # Reads data from the first sheet
.EXAMPLE
    $networkData = Read-ExcelSheet -Workbook $inputWorkbook -SheetIndex 1 |
        Where-Object { $_.IP -like "192.168.*" }
    # Reads data and filters it
.NOTES
    Source: Ping-Networks project
    First row is treated as headers and not included in output data.
#>
function Read-ExcelSheet {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        $Workbook,

        [Parameter(Mandatory = $false)]
        [int]$SheetIndex = 1
    )

    $sheet = $null
    try {
        $sheet = $Workbook.Sheets.Item($SheetIndex)
        $usedRange = $sheet.UsedRange
        $rowCount = $usedRange.Rows.Count
        $colCount = $usedRange.Columns.Count

        $data = for ($row = 2; $row -le $rowCount; $row++) {
            $rowObject = New-Object PSObject
            for ($col = 1; $col -le $colCount; $col++) {
                $header = $usedRange.Cells.Item(1, $col).Text
                $value = $usedRange.Cells.Item($row, $col).Text
                $rowObject | Add-Member -MemberType NoteProperty -Name $header -Value $value
            }
            $rowObject
        }
        return $data
    }
    catch {
        Write-Error "Failed to read data from sheet: $_"
        return $null
    }
    finally {
        if ($sheet) {
            [System.Runtime.InteropServices.Marshal]::FinalReleaseComObject($sheet) | Out-Null
        }
    }
}
