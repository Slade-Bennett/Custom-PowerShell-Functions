<#
.SYNOPSIS
    Tests network connectivity to a target computer using ping.
.DESCRIPTION
    Performs a simple ping test to verify if a remote host is reachable
    over the network. Useful for pre-flight checks before attempting
    remote operations.
.PARAMETER ComputerName
    The hostname or IP address of the target computer.
.PARAMETER Count
    Number of ping attempts. Defaults to 2.
.OUTPUTS
    [bool] True if host responds to ping, False otherwise.
.EXAMPLE
    Test-HostConnectivity -ComputerName "192.168.1.1"
    # Returns $true if host responds
.EXAMPLE
    if (Test-HostConnectivity -ComputerName "SERVER01") {
        Write-Host "Server is reachable"
    }
.NOTES
    Source: BitlockerScript project
    Skips check for local computer (always returns $true).
#>
function Test-HostConnectivity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ComputerName,

        [Parameter(Mandatory = $false)]
        [int]$Count = 2
    )

    # Skip check for local computer
    if ($ComputerName -eq $env:COMPUTERNAME) {
        return $true
    }

    Write-Verbose "Testing network connectivity to $ComputerName"

    try {
        $pingResult = Test-Connection -ComputerName $ComputerName -Count $Count -Quiet -ErrorAction Stop

        if ($pingResult) {
            Write-Verbose "Network connectivity to $ComputerName confirmed"
            return $true
        }
        else {
            Write-Verbose "Cannot ping $ComputerName - host may be offline or blocking ICMP"
            return $false
        }
    }
    catch {
        Write-Verbose "Network connectivity test to $ComputerName failed: $($_.Exception.Message)"
        return $false
    }
}
