<#
.SYNOPSIS
    Generates a professional HTML report from scan/data results.
.DESCRIPTION
    Creates an interactive HTML report with:
    - Summary statistics and metadata
    - Sortable results table with all data
    - Visual pie chart showing status distribution
    - Professional CSS styling for easy sharing
    - Self-contained single-file output
    - Search and filter functionality
.PARAMETER Results
    Array of result objects. Objects should have at minimum:
    - Network (or similar grouping field)
    - Host (identifier)
    - Status (e.g., "Reachable", "Unreachable")
    - Hostname (optional additional info)
.PARAMETER OutputPath
    Full path where the HTML report should be saved.
.PARAMETER ScanMetadata
    Optional hashtable with metadata (ScanDate, Duration, etc.)
.PARAMETER Title
    Optional report title. Defaults to "Network Scan Report".
.OUTPUTS
    None. Creates an HTML file at the specified OutputPath.
.EXAMPLE
    $results = @(
        [PSCustomObject]@{Network="10.0.0.0/24"; Host="10.0.0.1"; Status="Reachable"; Hostname="router"}
        [PSCustomObject]@{Network="10.0.0.0/24"; Host="10.0.0.2"; Status="Unreachable"; Hostname="N/A"}
    )
    Export-HtmlReport -Results $results -OutputPath "C:\Reports\scan.html"
.NOTES
    Source: Ping-Networks project
    Self-contained HTML with embedded CSS and JavaScript (Chart.js CDN).
    Compatible with all modern browsers.
#>
function Export-HtmlReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [array]$Results,

        [Parameter(Mandatory = $true)]
        [string]$OutputPath,

        [Parameter(Mandatory = $false)]
        [hashtable]$ScanMetadata = @{},

        [Parameter(Mandatory = $false)]
        [string]$Title = "Network Scan Report"
    )

    # Calculate summary statistics
    $totalHosts = $Results.Count
    $reachableHosts = ($Results | Where-Object { $_.Status -eq "Reachable" }).Count
    $unreachableHosts = $totalHosts - $reachableHosts
    $reachablePercent = if ($totalHosts -gt 0) { [math]::Round(($reachableHosts / $totalHosts) * 100, 1) } else { 0 }
    $unreachablePercent = if ($totalHosts -gt 0) { [math]::Round(($unreachableHosts / $totalHosts) * 100, 1) } else { 0 }

    # Get unique networks
    $networks = ($Results | Select-Object -ExpandProperty Network -Unique -ErrorAction SilentlyContinue)
    $networkCount = if ($networks) { $networks.Count } else { 0 }

    # Extract metadata with defaults
    $scanDate = if ($ScanMetadata.ContainsKey('ScanDate')) { $ScanMetadata.ScanDate } else { Get-Date -Format "yyyy-MM-dd HH:mm:ss" }
    $duration = if ($ScanMetadata.ContainsKey('Duration')) { $ScanMetadata.Duration } else { "N/A" }

    # Generate HTML content
    $htmlContent = @"
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>$Title - $scanDate</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body { font-family: 'Segoe UI', Tahoma, sans-serif; background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); padding: 20px; min-height: 100vh; }
        .container { max-width: 1400px; margin: 0 auto; background: white; border-radius: 12px; box-shadow: 0 10px 40px rgba(0,0,0,0.2); overflow: hidden; }
        .header { background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white; padding: 40px; text-align: center; }
        .header h1 { font-size: 2.5em; margin-bottom: 10px; }
        .metadata { background: #f8f9fa; padding: 20px 40px; border-bottom: 1px solid #e0e0e0; display: flex; justify-content: space-around; flex-wrap: wrap; }
        .metadata-item { text-align: center; padding: 10px; }
        .metadata-label { font-size: 0.85em; color: #666; text-transform: uppercase; }
        .metadata-value { font-size: 1.3em; font-weight: bold; color: #333; margin-top: 5px; }
        .summary { padding: 40px; display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 20px; }
        .stat-card { background: linear-gradient(135deg, #f5f7fa 0%, #c3cfe2 100%); padding: 25px; border-radius: 8px; text-align: center; }
        .stat-card.success { background: linear-gradient(135deg, #84fab0 0%, #8fd3f4 100%); }
        .stat-card.danger { background: linear-gradient(135deg, #fa709a 0%, #fee140 100%); }
        .stat-number { font-size: 2.5em; font-weight: bold; color: #333; }
        .stat-label { font-size: 0.9em; color: #555; margin-top: 5px; text-transform: uppercase; }
        .chart-container { padding: 40px; text-align: center; }
        .chart-wrapper { max-width: 400px; margin: 0 auto; }
        .table-container { padding: 0 40px 40px 40px; }
        .search-box { padding: 10px 15px; border: 2px solid #e0e0e0; border-radius: 6px; font-size: 1em; width: 300px; margin-bottom: 20px; }
        table { width: 100%; border-collapse: collapse; background: white; }
        thead { background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white; }
        th { padding: 15px; text-align: left; cursor: pointer; }
        td { padding: 12px 15px; border-bottom: 1px solid #f0f0f0; }
        tr:hover { background: #f8f9fa; }
        .status-badge { display: inline-block; padding: 5px 12px; border-radius: 20px; font-size: 0.85em; font-weight: 600; }
        .status-reachable { background: #d4edda; color: #155724; }
        .status-unreachable { background: #f8d7da; color: #721c24; }
        .footer { background: #f8f9fa; padding: 20px; text-align: center; color: #666; }
    </style>
</head>
<body>
    <div class="container">
        <div class="header"><h1>$Title</h1></div>
        <div class="metadata">
            <div class="metadata-item"><div class="metadata-label">Scan Date</div><div class="metadata-value">$scanDate</div></div>
            <div class="metadata-item"><div class="metadata-label">Networks</div><div class="metadata-value">$networkCount</div></div>
            <div class="metadata-item"><div class="metadata-label">Duration</div><div class="metadata-value">$duration</div></div>
        </div>
        <div class="summary">
            <div class="stat-card"><div class="stat-number">$totalHosts</div><div class="stat-label">Total Hosts</div></div>
            <div class="stat-card success"><div class="stat-number">$reachableHosts</div><div class="stat-label">Reachable ($reachablePercent%)</div></div>
            <div class="stat-card danger"><div class="stat-number">$unreachableHosts</div><div class="stat-label">Unreachable ($unreachablePercent%)</div></div>
        </div>
        <div class="chart-container">
            <h2 style="margin-bottom: 30px;">Status Distribution</h2>
            <div class="chart-wrapper"><canvas id="statusChart"></canvas></div>
        </div>
        <div class="table-container">
            <h2 style="margin-bottom: 20px;">Detailed Results</h2>
            <input type="text" id="searchBox" class="search-box" placeholder="Search...">
            <table id="resultsTable">
                <thead><tr><th>Network</th><th>Host</th><th>Status</th><th>Hostname</th></tr></thead>
                <tbody>
"@

    foreach ($result in $Results) {
        $statusClass = if ($result.Status -eq "Reachable") { "status-reachable" } else { "status-unreachable" }
        $htmlContent += "<tr><td>$($result.Network)</td><td>$($result.Host)</td><td><span class='status-badge $statusClass'>$($result.Status)</span></td><td>$($result.Hostname)</td></tr>`n"
    }

    $htmlContent += @"
                </tbody>
            </table>
        </div>
        <div class="footer">Generated by PowerShell Function Library</div>
    </div>
    <script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.0/dist/chart.umd.min.js"></script>
    <script>
        new Chart(document.getElementById('statusChart').getContext('2d'), {
            type: 'pie',
            data: { labels: ['Reachable', 'Unreachable'], datasets: [{ data: [$reachableHosts, $unreachableHosts], backgroundColor: ['rgba(132, 250, 176, 0.8)', 'rgba(250, 112, 154, 0.8)'] }] },
            options: { responsive: true, plugins: { legend: { position: 'bottom' } } }
        });
        document.getElementById('searchBox').addEventListener('input', function() {
            const term = this.value.toLowerCase();
            document.querySelectorAll('#resultsTable tbody tr').forEach(row => {
                row.style.display = row.textContent.toLowerCase().includes(term) ? '' : 'none';
            });
        });
    </script>
</body>
</html>
"@

    try {
        $htmlContent | Out-File -FilePath $OutputPath -Encoding UTF8 -Force
        Write-Verbose "HTML report generated: $OutputPath"
    }
    catch {
        Write-Error "Failed to create HTML report at '$OutputPath': $_"
    }
}
