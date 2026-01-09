<#
.SYNOPSIS
    Calculates all usable host IP addresses within a given IP network and subnet mask.
.DESCRIPTION
    Performs subnet calculations to determine all valid host addresses within a network range.
    Supports any standard CIDR notation (/8 through /30).

    SUBNET CALCULATION METHODOLOGY:
    1. Convert IP and subnet mask to byte arrays
    2. Calculate network address using bitwise AND (IP & Mask)
    3. Calculate broadcast address using bitwise OR with inverted mask
    4. Convert addresses to 32-bit integers for enumeration
    5. Generate all IPs between network+1 and broadcast-1 (usable hosts)

    This approach works for ANY CIDR:
    - /24 (255.255.255.0): 254 usable hosts (.1 to .254)
    - /28 (255.255.255.240): 14 usable hosts
    - /30 (255.255.255.252): 2 usable hosts (point-to-point links)
    - /16 (255.255.0.0): 65,534 usable hosts
.PARAMETER IP
    The IP address of the network (e.g., "192.168.1.0" or any IP in the subnet).
.PARAMETER SubnetMask
    The subnet mask in dotted-decimal notation (e.g., "255.255.255.0").
.OUTPUTS
    [string[]] Array of all usable IP addresses in the subnet, excluding
    network and broadcast addresses. Returns $null if no usable hosts exist.
.EXAMPLE
    Get-UsableHosts -IP "192.168.1.0" -SubnetMask "255.255.255.0"
    # Returns 254 IPs from 192.168.1.1 to 192.168.1.254 (/24 network)
.EXAMPLE
    Get-UsableHosts -IP "10.0.0.0" -SubnetMask "255.255.255.240"
    # Returns 14 IPs from 10.0.0.1 to 10.0.0.14 (/28 network)
.EXAMPLE
    Get-UsableHosts -IP "172.16.5.100" -SubnetMask "255.255.255.252"
    # Returns 2 IPs for a /30 point-to-point network
.NOTES
    Source: Ping-Networks project
    Uses bitwise operations for accurate subnet calculations.
    Supports all standard IPv4 CIDR notations.
#>
function Get-UsableHosts {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^((25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$')]
        [string]$IP,

        [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true)]
        [ValidatePattern('^((25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)$')]
        [string]$SubnetMask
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
        # Step 1: Convert IP and subnet mask to byte arrays (4 bytes each)
        $ipBytes = ConvertTo-Bytes $IP
        $maskBytes = ConvertTo-Bytes $SubnetMask

        # Step 2: Calculate network address using bitwise AND operation
        $networkBytes = for ($i = 0; $i -lt 4; $i++) {
            $ipBytes[$i] -band $maskBytes[$i]
        }

        # Step 3: Calculate inverted mask (host bits)
        $invertedMaskBytes = $maskBytes | ForEach-Object { -bnot $_ -band 0xFF }

        # Step 4: Calculate broadcast address using bitwise OR
        $broadcastBytes = for ($i = 0; $i -lt 4; $i++) {
            $networkBytes[$i] -bor $invertedMaskBytes[$i]
        }

        # Step 5: Convert to 32-bit integers for easy enumeration
        $firstUsable = (BytesToUInt32 $networkBytes) + 1
        $lastUsable = (BytesToUInt32 $broadcastBytes) - 1

        # Validate that we have usable hosts (e.g., /31 or /32 have none)
        if ($firstUsable -gt $lastUsable) {
            Write-Warning "No usable hosts in network $IP/$SubnetMask (subnet too small)."
            return $null
        }

        # Step 6: Generate all IP addresses in the usable range
        $usable = @()
        for ($i = $firstUsable; $i -le $lastUsable; $i++) {
            $bytes = [BitConverter]::GetBytes($i)
            $usable += [System.Net.IPAddress]::new(($bytes[3], $bytes[2], $bytes[1], $bytes[0])).IPAddressToString
        }

        Write-Verbose "Calculated $($usable.Count) usable hosts for $IP/$SubnetMask"
        return $usable
    }
    catch {
        Write-Error "Failed to calculate usable hosts for IP '$IP' and SubnetMask '$SubnetMask'. Error: $_"
        return $null
    }
}
