<#
.SYNOPSIS
    Writes an array of PSCustomObjects to a worksheet in an Excel workbook.
.DESCRIPTION
    Writes data from an array of PSCustomObjects to an Excel worksheet.
    It automatically uses the property names of the first object as headers.
    Optionally applies color formatting to cells in a specified column
    based on a provided color map.
.PARAMETER Workbook
    The Excel Workbook COM object to write to.
.PARAMETER Data
    An array of PSCustomObjects to write to the worksheet.
.PARAMETER WorksheetName
    The name of the worksheet to write to. If the sheet exists, its content
    will be cleared. If it does not exist, a new sheet will be created.
    Defaults to 'Sheet1'.
.PARAMETER ColorColumn
    (Optional) The name of the column whose cells should be colored based
    on their values. Defaults to 'Status'.
.PARAMETER ColorMap
    (Optional) A hashtable where keys are cell values (strings) and values
    are Excel color codes (integers). Defaults to mapping 'Reachable' to
    green and 'Unreachable' to red.
.EXAMPLE
    $data = @(
        [PSCustomObject]@{ Host = "192.168.1.1"; Status = "Reachable" },
        [PSCustomObject]@{ Host = "192.168.1.2"; Status = "Unreachable" }
    )
    Write-ExcelSheet -Workbook $workbook -Data $data -WorksheetName "Ping Results"
    # Writes data with default coloring
.EXAMPLE
    $customMap = @{ "SUCCESS" = 65535; "FAILURE" = 255 }  # Yellow and Red
    Write-ExcelSheet -Workbook $workbook -Data $data -WorksheetName "Results" `
        -ColorColumn "Result" -ColorMap $customMap
.NOTES
    Source: Ping-Networks project
    Color codes: Green = 5296274, Red = 255, Yellow = 65535
#>
function Write-ExcelSheet {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        $Workbook,

        [Parameter(Mandatory = $true)]
        [object[]]$Data,

        [Parameter(Mandatory = $false)]
        [string]$WorksheetName = 'Sheet1',

        [Parameter(Mandatory = $false)]
        [string]$ColorColumn = 'Status',

        [Parameter(Mandatory = $false)]
        [hashtable]$ColorMap = @{
            'Reachable'   = 5296274  # Green
            'Unreachable' = 255      # Red
        }
    )

    $sheet = $null
    try {
        try {
            $sheet = $Workbook.Sheets.Item($WorksheetName)
            $sheet.Cells.Clear()
        } catch {
            $sheet = $Workbook.Sheets.Add()
            $sheet.Name = $WorksheetName
        }

        # Write headers
        if ($Data.Count -gt 0) {
            $headers = $Data[0].PSObject.Properties.Name
            Write-Verbose "Write-ExcelSheet: Writing headers: ($($headers -join ', ')) to sheet '$WorksheetName'."

            for ($i = 0; $i -lt $headers.Length; $i++) {
                $sheet.Cells.Item(1, $i + 1) = $headers[$i]
            }

            $headerRange = $sheet.Range("A1", $sheet.Cells.Item(1, $headers.Length))
            $headerRange.Font.Bold = $true
            $headerRange.Interior.ColorIndex = 15
            $headerRange.Borders.LineStyle = 1

            # Write data
            for ($row = 0; $row -lt $Data.Length; $row++) {
                for ($col = 0; $col -lt $headers.Length; $col++) {
                    $cell = $sheet.Cells.Item($row + 2, $col + 1)
                    $value = $Data[$row].($headers[$col])
                    $cell.Value = [string]$value

                    # Apply color if this is the designated column
                    if (($headers[$col] -eq $ColorColumn) -and $ColorMap.ContainsKey($value)) {
                        $cell.Interior.Color = $ColorMap[$value]
                    }
                }
            }

            $sheet.Columns.AutoFit()
        }
    }
    catch {
        Write-Error "Failed to write data to sheet '$WorksheetName': $_"
    }
    finally {
        if ($sheet) {
            [System.Runtime.InteropServices.Marshal]::FinalReleaseComObject($sheet) | Out-Null
        }
    }
}
