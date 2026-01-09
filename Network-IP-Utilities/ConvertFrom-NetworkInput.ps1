<#
.SYNOPSIS
    Parses and normalizes network input from various formats.
.DESCRIPTION
    Accepts network definitions in multiple formats and normalizes them
    to a standard format with IP, SubnetMask, and CIDR properties.

    SUPPORTED INPUT FORMATS:
    1. CIDR Notation: "10.0.0.0/24" - Auto-calculates subnet mask
    2. IP Range: "10.0.0.1-10.0.0.50" - Scans specific range
    3. Single IP: "172.16.0.1" - Treats as single-host range
    4. Object with 'Network' property containing CIDR/Range
    5. Traditional Object with IP, 'Subnet Mask', and CIDR properties
.PARAMETER NetworkInput
    The network specification in any supported format (string or object).
.OUTPUTS
    [PSCustomObject] Normalized object with properties: IP, SubnetMask, CIDR, Format, Range
.EXAMPLE
    ConvertFrom-NetworkInput -NetworkInput "10.0.0.0/24"
    # Returns: @{ IP = "10.0.0.0"; SubnetMask = "255.255.255.0"; CIDR = 24; Format = "CIDR" }
.EXAMPLE
    ConvertFrom-NetworkInput -NetworkInput "192.168.1.1-192.168.1.50"
    # Returns: @{ IP = "192.168.1.1"; SubnetMask = $null; CIDR = $null; Format = "Range"; Range = @("192.168.1.1", "192.168.1.50") }
.EXAMPLE
    $obj = [PSCustomObject]@{ IP = "10.0.0.0"; 'Subnet Mask' = "255.255.255.0"; CIDR = "24" }
    ConvertFrom-NetworkInput -NetworkInput $obj
    # Returns normalized object
.NOTES
    Source: Ping-Networks project
    Requires ConvertFrom-CIDR function for CIDR notation support.
#>
function ConvertFrom-NetworkInput {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        $NetworkInput
    )

    # Helper: Convert CIDR to subnet mask
    function ConvertFrom-CIDR {
        param([int]$CIDR)
        $mask = ([Math]::Pow(2, 32) - 1) -band ([Math]::Pow(2, 32) - [Math]::Pow(2, (32 - $CIDR)))
        $bytes = [BitConverter]::GetBytes([uint32]$mask)
        [Array]::Reverse($bytes)
        return "$($bytes[0]).$($bytes[1]).$($bytes[2]).$($bytes[3])"
    }

    # Helper: Parse string-based network input
    function ConvertFrom-NetworkString {
        param([string]$NetworkString)

        # CIDR Notation: "10.0.0.0/24"
        if ($NetworkString -match '^(\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})/(\d{1,2})$') {
            $ip = $matches[1]
            $cidr = [int]$matches[2]

            if ($cidr -lt 0 -or $cidr -gt 32) {
                Write-Error "Invalid CIDR value '$cidr'. Must be between 0 and 32."
                return $null
            }

            $subnetMask = ConvertFrom-CIDR -CIDR $cidr

            return [PSCustomObject]@{
                IP = $ip
                SubnetMask = $subnetMask
                CIDR = $cidr
                Format = "CIDR"
                Range = $null
            }
        }

        # IP Range: "10.0.0.1-10.0.0.50"
        if ($NetworkString -match '^(\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})-(\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})$') {
            $startIP = $matches[1]
            $endIP = $matches[2]

            try {
                [System.Net.IPAddress]::Parse($startIP) | Out-Null
                [System.Net.IPAddress]::Parse($endIP) | Out-Null
            }
            catch {
                Write-Error "Invalid IP address in range '$NetworkString'. Error: $_"
                return $null
            }

            return [PSCustomObject]@{
                IP = $startIP
                SubnetMask = $null
                CIDR = $null
                Format = "Range"
                Range = @($startIP, $endIP)
            }
        }

        # Single IP: "10.0.0.1"
        if ($NetworkString -match '^(\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3})$') {
            $singleIP = $matches[1]

            try {
                [System.Net.IPAddress]::Parse($singleIP) | Out-Null
            }
            catch {
                Write-Error "Invalid IP address: '$NetworkString'. Error: $_"
                return $null
            }

            return [PSCustomObject]@{
                IP = $singleIP
                SubnetMask = $null
                CIDR = $null
                Format = "Range"
                Range = @($singleIP, $singleIP)
            }
        }

        Write-Error "Invalid network string format: '$NetworkString'. Expected CIDR (10.0.0.0/24), Range (10.0.0.1-10.0.0.50), or Single IP."
        return $null
    }

    # Helper: Parse object-based network input
    function ConvertFrom-NetworkObject {
        param($NetworkObject)

        if ($NetworkObject.CIDR -and -not $NetworkObject.'Subnet Mask') {
            $cidrValue = [int]$NetworkObject.CIDR
            if ($cidrValue -lt 0 -or $cidrValue -gt 32) {
                Write-Error "Invalid CIDR value '$cidrValue'. Must be between 0 and 32."
                return $null
            }
            $subnetMask = ConvertFrom-CIDR -CIDR $cidrValue
        }
        else {
            $subnetMask = $NetworkObject.'Subnet Mask'
        }

        $cidr = if ($NetworkObject.CIDR) { [int]$NetworkObject.CIDR } else { $null }

        return [PSCustomObject]@{
            IP = $NetworkObject.IP
            SubnetMask = $subnetMask
            CIDR = $cidr
            Format = "Traditional"
            Range = $null
        }
    }

    try {
        # Case 1: String input
        if ($NetworkInput -is [string]) {
            return ConvertFrom-NetworkString -NetworkString $NetworkInput
        }

        # Case 2: Object with 'Network' property
        if ($NetworkInput.PSObject.Properties['Network'] -and $NetworkInput.Network) {
            return ConvertFrom-NetworkInput -NetworkInput $NetworkInput.Network
        }

        # Case 3: Traditional object format
        if ($NetworkInput.IP -and ($NetworkInput.'Subnet Mask' -or $NetworkInput.CIDR)) {
            return ConvertFrom-NetworkObject -NetworkObject $NetworkInput
        }

        $inputJson = try { $NetworkInput | ConvertTo-Json -Compress -Depth 1 } catch { "$NetworkInput" }
        Write-Error "Invalid network input format. Your input: $inputJson"
        return $null
    }
    catch {
        Write-Error "Failed to parse network input. Error: $_"
        return $null
    }
}
