<#
.SYNOPSIS
    Exports data results to CSV format.
.DESCRIPTION
    Creates a CSV file from an array of objects. Simple wrapper around
    Export-Csv with sensible defaults for report generation.
.PARAMETER Results
    Array of result objects to export.
.PARAMETER OutputPath
    Full path where the CSV file should be saved.
.PARAMETER NoTypeInformation
    Excludes the #TYPE information header. Defaults to $true.
.PARAMETER Delimiter
    The delimiter character. Defaults to comma (,).
.OUTPUTS
    None. Creates a CSV file at the specified OutputPath.
.EXAMPLE
    $results = @(
        [PSCustomObject]@{Name="Server1"; Status="Online"; IP="10.0.0.1"}
        [PSCustomObject]@{Name="Server2"; Status="Offline"; IP="10.0.0.2"}
    )
    Export-CsvReport -Results $results -OutputPath "C:\Reports\servers.csv"
.EXAMPLE
    Export-CsvReport -Results $data -OutputPath "output.csv" -Delimiter ";"
    # Creates semicolon-delimited file (useful for European locales)
.NOTES
    Simple utility function for consistent CSV output.
#>
function Export-CsvReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [array]$Results,

        [Parameter(Mandatory = $true)]
        [string]$OutputPath,

        [Parameter(Mandatory = $false)]
        [switch]$NoTypeInformation = $true,

        [Parameter(Mandatory = $false)]
        [string]$Delimiter = ","
    )

    try {
        $Results | Export-Csv -Path $OutputPath -NoTypeInformation:$NoTypeInformation -Delimiter $Delimiter -Force
        Write-Verbose "CSV report generated: $OutputPath"
    }
    catch {
        Write-Error "Failed to create CSV report at '$OutputPath': $_"
    }
}
