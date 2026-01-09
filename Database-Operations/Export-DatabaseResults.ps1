<#
.SYNOPSIS
    Exports results to a SQL Server database.
.DESCRIPTION
    Inserts scan metadata and results into the database tables.
    Uses batch inserts for performance with large datasets.
.PARAMETER Results
    Array of result objects to export.
.PARAMETER ScanMetadata
    Hashtable containing scan metadata.
.PARAMETER ConnectionString
    Database connection string.
.PARAMETER DatabaseType
    Type of database: 'SQLServer', 'MySQL', or 'PostgreSQL'
.OUTPUTS
    [int] ScanId of the inserted scan record.
.EXAMPLE
    $metadata = @{
        ScanDate = Get-Date
        Duration = "00:05:32"
        NetworkCount = 5
        InputFile = "C:\Data\networks.csv"
    }
    $scanId = Export-DatabaseResults -Results $results -ScanMetadata $metadata `
        -ConnectionString $connString -DatabaseType "SQLServer"
.NOTES
    Source: Ping-Networks project
    Uses batch size of 100 records for performance.
#>
function Export-DatabaseResults {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [array]$Results,

        [Parameter(Mandatory = $true)]
        [hashtable]$ScanMetadata,

        [Parameter(Mandatory = $true)]
        [string]$ConnectionString,

        [Parameter(Mandatory = $true)]
        [ValidateSet('SQLServer', 'MySQL', 'PostgreSQL')]
        [string]$DatabaseType
    )

    Write-Verbose "Exporting results to $DatabaseType database"

    try {
        $connection = New-Object System.Data.SqlClient.SqlConnection($ConnectionString)
        $connection.Open()

        # Insert scan metadata
        $insertScan = @"
INSERT INTO [dbo].[Scans] (
    [ScanDate], [ScanStartTime], [ScanEndTime], [Duration], [NetworkCount],
    [TotalHostsScanned], [TotalHostsReachable], [TotalHostsUnreachable],
    [InputFile], [OutputDirectory], [Throttle]
)
VALUES (
    @ScanDate, @ScanStartTime, @ScanEndTime, @Duration, @NetworkCount,
    @TotalHostsScanned, @TotalHostsReachable, @TotalHostsUnreachable,
    @InputFile, @OutputDirectory, @Throttle
);
SELECT CAST(SCOPE_IDENTITY() AS INT);
"@

        $command = $connection.CreateCommand()
        $command.CommandText = $insertScan

        # Add parameters
        $command.Parameters.AddWithValue("@ScanDate", $ScanMetadata.ScanDate) | Out-Null
        $command.Parameters.AddWithValue("@ScanStartTime", $(if ($ScanMetadata.ScanStartTime) { $ScanMetadata.ScanStartTime } else { [DBNull]::Value })) | Out-Null
        $command.Parameters.AddWithValue("@ScanEndTime", $(if ($ScanMetadata.ScanEndTime) { $ScanMetadata.ScanEndTime } else { [DBNull]::Value })) | Out-Null
        $command.Parameters.AddWithValue("@Duration", $(if ($ScanMetadata.Duration) { $ScanMetadata.Duration } else { [DBNull]::Value })) | Out-Null
        $command.Parameters.AddWithValue("@NetworkCount", $(if ($ScanMetadata.NetworkCount) { $ScanMetadata.NetworkCount } else { 0 })) | Out-Null
        $command.Parameters.AddWithValue("@TotalHostsScanned", $Results.Count) | Out-Null

        $reachableCount = ($Results | Where-Object { $_.Status -eq "Reachable" }).Count
        $command.Parameters.AddWithValue("@TotalHostsReachable", $reachableCount) | Out-Null
        $command.Parameters.AddWithValue("@TotalHostsUnreachable", ($Results.Count - $reachableCount)) | Out-Null

        $command.Parameters.AddWithValue("@InputFile", $(if ($ScanMetadata.InputFile) { $ScanMetadata.InputFile } else { [DBNull]::Value })) | Out-Null
        $command.Parameters.AddWithValue("@OutputDirectory", $(if ($ScanMetadata.OutputDirectory) { $ScanMetadata.OutputDirectory } else { [DBNull]::Value })) | Out-Null
        $command.Parameters.AddWithValue("@Throttle", $(if ($ScanMetadata.Throttle) { $ScanMetadata.Throttle } else { [DBNull]::Value })) | Out-Null

        $scanId = $command.ExecuteScalar()
        Write-Verbose "Inserted scan with ScanId: $scanId"

        # Insert results in batches
        $batchSize = 100
        $totalResults = $Results.Count
        $processedCount = 0

        Write-Progress -Activity "Exporting to Database" -Status "Inserting results..." -PercentComplete 0

        for ($i = 0; $i -lt $totalResults; $i += $batchSize) {
            $batch = $Results[$i..[Math]::Min($i + $batchSize - 1, $totalResults - 1)]

            foreach ($result in $batch) {
                $insertResult = @"
INSERT INTO [dbo].[ScanResults] ([ScanId], [Network], [Host], [Status], [Hostname],
    [ResponseTimeMin], [ResponseTimeMax], [ResponseTimeAvg], [PacketLoss], [PingsSent], [PingsReceived])
VALUES (@ScanId, @Network, @Host, @Status, @Hostname,
    @ResponseTimeMin, @ResponseTimeMax, @ResponseTimeAvg, @PacketLoss, @PingsSent, @PingsReceived);
"@

                $cmdResult = $connection.CreateCommand()
                $cmdResult.CommandText = $insertResult
                $cmdResult.Parameters.AddWithValue("@ScanId", $scanId) | Out-Null
                $cmdResult.Parameters.AddWithValue("@Network", $result.Network) | Out-Null
                $cmdResult.Parameters.AddWithValue("@Host", $result.Host) | Out-Null
                $cmdResult.Parameters.AddWithValue("@Status", $result.Status) | Out-Null
                $cmdResult.Parameters.AddWithValue("@Hostname", $(if ($result.Hostname) { $result.Hostname } else { [DBNull]::Value })) | Out-Null
                $cmdResult.Parameters.AddWithValue("@ResponseTimeMin", $(if ($result.ResponseTimeMin) { $result.ResponseTimeMin } else { [DBNull]::Value })) | Out-Null
                $cmdResult.Parameters.AddWithValue("@ResponseTimeMax", $(if ($result.ResponseTimeMax) { $result.ResponseTimeMax } else { [DBNull]::Value })) | Out-Null
                $cmdResult.Parameters.AddWithValue("@ResponseTimeAvg", $(if ($result.ResponseTimeAvg) { $result.ResponseTimeAvg } else { [DBNull]::Value })) | Out-Null
                $cmdResult.Parameters.AddWithValue("@PacketLoss", $(if ($result.PacketLoss) { $result.PacketLoss } else { [DBNull]::Value })) | Out-Null
                $cmdResult.Parameters.AddWithValue("@PingsSent", $(if ($result.PingsSent) { $result.PingsSent } else { [DBNull]::Value })) | Out-Null
                $cmdResult.Parameters.AddWithValue("@PingsReceived", $(if ($result.PingsReceived) { $result.PingsReceived } else { [DBNull]::Value })) | Out-Null

                $cmdResult.ExecuteNonQuery() | Out-Null
                $processedCount++
            }

            $percentComplete = [Math]::Round(($processedCount / $totalResults) * 100)
            Write-Progress -Activity "Exporting to Database" -Status "Inserting results... ($processedCount/$totalResults)" -PercentComplete $percentComplete
        }

        Write-Progress -Activity "Exporting to Database" -Completed
        $connection.Close()

        Write-Host "Exported $totalResults results to database (ScanId: $scanId)" -ForegroundColor Green
        return $scanId
    }
    catch {
        Write-Error "Failed to export to database: $($_.Exception.Message)"
        throw
    }
}
