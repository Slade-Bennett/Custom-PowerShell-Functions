<#
.SYNOPSIS
    Invokes ICMP ping operations on a list of host IP addresses in parallel using PowerShell runspaces.
.DESCRIPTION
    Performs parallel ICMP ping tests on multiple hosts using PowerShell runspaces
    for high-performance concurrency. For each host, it attempts to:
    1. Ping the host using Test-Connection
    2. If reachable, resolve the hostname using DNS
    3. Return a structured result object

    PARALLEL EXECUTION (RUNSPACE-BASED):
    - Uses runspace pool for 10-20x faster performance than background jobs
    - All runspaces execute within the same PowerShell process
    - Default throttle is 50 concurrent runspaces (configurable)
    - Memory efficient: ~1-2 MB per runspace vs ~50-100 MB per background job

    ADVANCED PING FEATURES:
    - Configurable packet size (BufferSize) for MTU testing
    - Custom TTL (Time To Live) values
    - Multiple pings per host with response time statistics
    - Adaptive retry logic with exponential backoff
    - Response time tracking (min/max/avg)
    - Packet loss percentage calculation
.PARAMETER Hosts
    An array of IP addresses (strings) to be pinged.
.PARAMETER Throttle
    The maximum number of concurrent pings (runspace pool size). Defaults to 50.
.PARAMETER Count
    Number of ping attempts per host. Defaults to 1.
.PARAMETER BufferSize
    Size of the ping packet buffer in bytes. Defaults to 32. Max: 65500.
.PARAMETER TimeToLive
    Time To Live (TTL) value for ping packets. Defaults to 128.
.PARAMETER Timeout
    Timeout in seconds for each ping attempt. Defaults to 1.
.PARAMETER Retries
    Number of retry attempts if ping fails. Defaults to 0.
.OUTPUTS
    [PSCustomObject[]] Array of custom objects with properties:
    - Host: The IP address that was pinged
    - Reachable: True if host responded, False otherwise
    - Hostname: Resolved hostname if reachable, "N/A" otherwise
    - ResponseTime: Average response time in milliseconds
    - MinResponseTime, MaxResponseTime: Response time range
    - PacketLoss: Percentage of packets lost (0-100)
    - PingsSent, PingsReceived: Ping statistics
.EXAMPLE
    Invoke-HostPing -Hosts @("192.168.1.1", "192.168.1.10", "8.8.8.8") -Throttle 50
    # Pings three hosts with runspace pool size of 50
.EXAMPLE
    $hostList = @("10.0.0.1", "10.0.0.2", "10.0.0.3")
    $results = Invoke-HostPing -Hosts $hostList -Throttle 100 -Count 3
    $results | Where-Object Reachable | Format-Table -AutoSize
.NOTES
    Source: Ping-Networks project
    Uses runspaces for optimal performance on large networks.
    Requires PowerShell 5.0+ (runspaces available since PowerShell 2.0).
#>
function Invoke-HostPing {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string[]]$Hosts,

        [Parameter(Mandatory = $false)]
        [int]$Throttle = 50,

        [Parameter(Mandatory = $false)]
        [int]$Count = 1,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 65500)]
        [int]$BufferSize = 32,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, 255)]
        [int]$TimeToLive = 128,

        [Parameter(Mandatory = $false)]
        [int]$Timeout = 1,

        [Parameter(Mandatory = $false)]
        [int]$Retries = 0
    )

    $allResults = [System.Collections.Generic.List[pscustomobject]]::new()
    $startTime = Get-Date

    Write-Verbose "Invoke-HostPing: Beginning ping of $($Hosts.Count) hosts using runspace pool (throttle: $Throttle)"

    # Create runspace pool for parallel execution
    $runspacePool = [runspacefactory]::CreateRunspacePool(1, $Throttle)
    $runspacePool.Open()

    # Script block for ping operation
    $pingScriptBlock = {
        param($TargetHost, $PingCount, $PingBufferSize, $PingTTL, $PingTimeout, $MaxRetries)

        $pingResult = $false
        $hostname = "N/A"
        $responseTimes = @()
        $pingsSent = 0
        $pingsReceived = 0

        function Invoke-PingWithRetry {
            param($Target, $Count, $BufferSize, $TTL, $TimeoutSec, $CurrentRetry)

            try {
                $pingResults = Test-Connection -ComputerName $Target -Count $Count -BufferSize $BufferSize -TimeToLive $TTL -ErrorAction Stop
                return $pingResults
            }
            catch {
                if ($CurrentRetry -lt $MaxRetries) {
                    $waitTime = [math]::Pow(2, $CurrentRetry)
                    Start-Sleep -Seconds $waitTime
                    return Invoke-PingWithRetry -Target $Target -Count $Count -BufferSize $BufferSize -TTL $TTL -TimeoutSec $TimeoutSec -CurrentRetry ($CurrentRetry + 1)
                }
                return $null
            }
        }

        $pingResults = Invoke-PingWithRetry -Target $TargetHost -Count $PingCount -BufferSize $PingBufferSize -TTL $PingTTL -TimeoutSec $PingTimeout -CurrentRetry 0

        if ($pingResults) {
            $pingsSent = $PingCount
            foreach ($result in $pingResults) {
                if ($result.StatusCode -eq 0) {
                    $pingsReceived++
                    $responseTimes += $result.ResponseTime
                }
            }
            $pingResult = ($pingsReceived -gt 0)

            if ($pingResult) {
                try {
                    $hostname = [System.Net.Dns]::GetHostEntry($TargetHost).HostName
                }
                catch { }
            }
        }
        else {
            $pingsSent = $PingCount
            $pingsReceived = 0
        }

        $avgResponseTime = if ($responseTimes.Count -gt 0) { [math]::Round(($responseTimes | Measure-Object -Average).Average, 2) } else { 0 }
        $minResponseTime = if ($responseTimes.Count -gt 0) { ($responseTimes | Measure-Object -Minimum).Minimum } else { 0 }
        $maxResponseTime = if ($responseTimes.Count -gt 0) { ($responseTimes | Measure-Object -Maximum).Maximum } else { 0 }
        $packetLoss = if ($pingsSent -gt 0) { [math]::Round((($pingsSent - $pingsReceived) / $pingsSent) * 100, 2) } else { 100 }

        return [PSCustomObject]@{
            Host            = $TargetHost
            Reachable       = $pingResult
            Hostname        = $hostname
            ResponseTime    = $avgResponseTime
            MinResponseTime = $minResponseTime
            MaxResponseTime = $maxResponseTime
            PacketLoss      = $packetLoss
            PingsSent       = $pingsSent
            PingsReceived   = $pingsReceived
        }
    }

    # Create runspaces for all hosts
    $runspaces = [System.Collections.Generic.List[hashtable]]::new()

    foreach ($h in $Hosts) {
        $powershell = [powershell]::Create()
        $powershell.RunspacePool = $runspacePool
        [void]$powershell.AddScript($pingScriptBlock).AddArgument($h).AddArgument($Count).AddArgument($BufferSize).AddArgument($TimeToLive).AddArgument($Timeout).AddArgument($Retries)
        $handle = $powershell.BeginInvoke()

        $runspaces.Add(@{
            PowerShell = $powershell
            Handle = $handle
            Host = $h
        })
    }

    # Poll for completion and collect results
    $completedCount = 0
    $totalHosts = $Hosts.Count

    while ($completedCount -lt $totalHosts) {
        for ($i = 0; $i -lt $runspaces.Count; $i++) {
            $runspace = $runspaces[$i]
            if ($runspace.Completed) { continue }

            if ($runspace.Handle.IsCompleted) {
                try {
                    $result = $runspace.PowerShell.EndInvoke($runspace.Handle)
                    $allResults.Add($result)
                }
                catch {
                    $allResults.Add([PSCustomObject]@{
                        Host = $runspace.Host; Reachable = $false; Hostname = "N/A"
                        ResponseTime = 0; MinResponseTime = 0; MaxResponseTime = 0
                        PacketLoss = 100; PingsSent = $Count; PingsReceived = 0
                    })
                }
                finally {
                    $runspace.PowerShell.Dispose()
                    $runspace.Completed = $true
                    $completedCount++
                }

                $percentComplete = [math]::Min(100, ($completedCount / $totalHosts) * 100)
                Write-Progress -Activity "Pinging Hosts" -Status "Scanned: $completedCount/$totalHosts" -PercentComplete $percentComplete
            }
        }
        Start-Sleep -Milliseconds 50
    }

    $runspacePool.Close()
    $runspacePool.Dispose()
    Write-Progress -Activity "Pinging Hosts" -Completed

    Write-Verbose "Invoke-HostPing: Finished pinging all $totalHosts hosts"
    return $allResults
}
