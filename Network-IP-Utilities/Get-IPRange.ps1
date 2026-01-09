<#
.SYNOPSIS
    Generates all IP addresses between a start and end IP (inclusive).
.DESCRIPTION
    Expands an IP range into all individual IP addresses.
    Used when you need to enumerate IPs in a range like "10.0.0.1-10.0.0.50".
.PARAMETER StartIP
    The first IP address in the range.
.PARAMETER EndIP
    The last IP address in the range.
.OUTPUTS
    [string[]] Array of all IP addresses in the range.
.EXAMPLE
    Get-IPRange -StartIP "192.168.1.1" -EndIP "192.168.1.5"
    # Returns: @("192.168.1.1", "192.168.1.2", "192.168.1.3", "192.168.1.4", "192.168.1.5")
.EXAMPLE
    Get-IPRange -StartIP "10.0.0.1" -EndIP "10.0.0.10"
    # Returns 10 IP addresses from 10.0.0.1 to 10.0.0.10
.EXAMPLE
    # Get a single IP
    Get-IPRange -StartIP "192.168.1.100" -EndIP "192.168.1.100"
    # Returns: @("192.168.1.100")
.NOTES
    Source: Ping-Networks project
    Uses comma operator to force array return (prevents PowerShell from unwrapping single-element arrays).
#>
function Get-IPRange {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$StartIP,

        [Parameter(Mandatory = $true)]
        [string]$EndIP
    )

    # Helper function: Convert IP to bytes
    function ConvertTo-Bytes($ip) {
        return [System.Net.IPAddress]::Parse($ip).GetAddressBytes()
    }

    # Helper function: Convert bytes to UInt32
    function BytesToUInt32($bytes) {
        return [BitConverter]::ToUInt32(($bytes[3], $bytes[2], $bytes[1], $bytes[0]), 0)
    }

    try {
        # Convert IPs to 32-bit integers
        $startBytes = ConvertTo-Bytes $StartIP
        $endBytes = ConvertTo-Bytes $EndIP
        $startInt = BytesToUInt32 $startBytes
        $endInt = BytesToUInt32 $endBytes

        # Validate range
        if ($startInt -gt $endInt) {
            Write-Error "Start IP '$StartIP' is greater than End IP '$EndIP'"
            return $null
        }

        # Generate all IPs in the range
        $ips = @()
        for ($i = $startInt; $i -le $endInt; $i++) {
            $bytes = [BitConverter]::GetBytes($i)
            $ips += [System.Net.IPAddress]::new(($bytes[3], $bytes[2], $bytes[1], $bytes[0])).IPAddressToString
        }

        Write-Verbose "Generated $($ips.Count) IPs from range $StartIP-$EndIP"
        # Use comma operator to force array return (prevents PowerShell from unwrapping single-element arrays)
        return ,$ips
    }
    catch {
        Write-Error "Failed to generate IP range from '$StartIP' to '$EndIP': $_"
        return $null
    }
}
