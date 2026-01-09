<#
.SYNOPSIS
    Converts a CIDR prefix length to a subnet mask.
.DESCRIPTION
    Converts a CIDR notation prefix (e.g., 24 for /24) to its dotted-decimal
    subnet mask representation (e.g., "255.255.255.0").
.PARAMETER CIDR
    The CIDR prefix length (integer from 0 to 32).
.OUTPUTS
    [string] The subnet mask in dotted-decimal notation.
.EXAMPLE
    ConvertFrom-CIDR -CIDR 24
    # Returns "255.255.255.0"
.EXAMPLE
    ConvertFrom-CIDR -CIDR 28
    # Returns "255.255.255.240"
.EXAMPLE
    ConvertFrom-CIDR -CIDR 16
    # Returns "255.255.0.0"
.NOTES
    Source: Ping-Networks project
    Uses bitwise operations for accurate subnet mask calculation.
#>
function ConvertFrom-CIDR {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateRange(0, 32)]
        [int]$CIDR
    )

    # Create a 32-bit integer with CIDR bits set to 1 from the left
    # Example: /24 = 11111111.11111111.11111111.00000000
    $mask = ([Math]::Pow(2, 32) - 1) -band ([Math]::Pow(2, 32) - [Math]::Pow(2, (32 - $CIDR)))

    # Convert to byte array (network byte order - big endian)
    $bytes = [BitConverter]::GetBytes([uint32]$mask)

    # Reverse for correct byte order
    [Array]::Reverse($bytes)

    # Convert to dotted-decimal notation
    return "$($bytes[0]).$($bytes[1]).$($bytes[2]).$($bytes[3])"
}
