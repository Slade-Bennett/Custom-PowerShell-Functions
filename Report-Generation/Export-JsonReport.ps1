<#
.SYNOPSIS
    Exports data results to JSON format.
.DESCRIPTION
    Creates a well-formatted JSON file containing results and metadata.
    The JSON output includes:
    - Scan/operation metadata (date, duration, summary statistics)
    - Detailed results array
    - Structured format suitable for programmatic consumption
.PARAMETER Results
    Array of result objects to export.
.PARAMETER OutputPath
    Full path where the JSON file should be saved.
.PARAMETER ScanMetadata
    Optional hashtable with metadata (ScanDate, Duration, etc.)
.OUTPUTS
    None. Creates a JSON file at the specified OutputPath.
.EXAMPLE
    $results = @(
        [PSCustomObject]@{Network="10.0.0.0/24"; Host="10.0.0.1"; Status="Reachable"; Hostname="router"}
    )
    Export-JsonReport -Results $results -OutputPath "C:\Reports\scan.json"
.EXAMPLE
    Export-JsonReport -Results $scanResults -OutputPath $jsonPath -ScanMetadata @{
        ScanDate = Get-Date
        Duration = "00:05:32"
    }
.NOTES
    Source: Ping-Networks project
    Uses ConvertTo-Json with -Depth 10 for complete serialization.
#>
function Export-JsonReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [array]$Results,

        [Parameter(Mandatory = $true)]
        [string]$OutputPath,

        [Parameter(Mandatory = $false)]
        [hashtable]$ScanMetadata = @{}
    )

    try {
        # Calculate summary statistics
        $totalHosts = $Results.Count
        $reachableHosts = ($Results | Where-Object { $_.Status -eq "Reachable" }).Count
        $unreachableHosts = $totalHosts - $reachableHosts
        $reachablePercent = if ($totalHosts -gt 0) { [math]::Round(($reachableHosts / $totalHosts) * 100, 2) } else { 0 }

        # Get unique networks
        $networks = ($Results | Select-Object -ExpandProperty Network -Unique -ErrorAction SilentlyContinue)
        $networkCount = if ($networks) { $networks.Count } else { 0 }

        # Extract metadata with defaults
        $scanDate = if ($ScanMetadata.ContainsKey('ScanDate')) { $ScanMetadata.ScanDate } else { Get-Date -Format "yyyy-MM-dd HH:mm:ss" }
        $duration = if ($ScanMetadata.ContainsKey('Duration')) { $ScanMetadata.Duration } else { "N/A" }

        # Create structured JSON object
        $jsonObject = [PSCustomObject]@{
            Metadata = [PSCustomObject]@{
                ScanDate = $scanDate
                Duration = $duration
                NetworksScanned = $networkCount
                TotalHosts = $totalHosts
                ReachableHosts = $reachableHosts
                UnreachableHosts = $unreachableHosts
                ReachablePercent = $reachablePercent
            }
            Networks = $networks
            Results = $Results
        }

        # Convert to JSON with proper formatting
        $jsonContent = $jsonObject | ConvertTo-Json -Depth 10

        # Write to file
        $jsonContent | Out-File -FilePath $OutputPath -Encoding UTF8 -Force
        Write-Verbose "JSON report generated: $OutputPath"
    }
    catch {
        Write-Error "Failed to create JSON report at '$OutputPath': $_"
    }
}
