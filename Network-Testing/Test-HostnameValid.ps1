<#
.SYNOPSIS
    Validates that a hostname can be resolved via DNS.
.DESCRIPTION
    Checks if the provided hostname resolves to an IP address using DNS.
    Useful for validating computer names before attempting network operations.
.PARAMETER Hostname
    The hostname to validate.
.OUTPUTS
    [bool] True if hostname resolves, False otherwise.
.EXAMPLE
    Test-HostnameValid -Hostname "server01.domain.com"
    # Returns $true if DNS resolves the name
.EXAMPLE
    if (Test-HostnameValid -Hostname $computerName) {
        # Proceed with remote operation
    }
.NOTES
    Source: BitlockerScript project
    Uses .NET DNS resolution for validation.
#>
function Test-HostnameValid {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Hostname
    )

    Write-Verbose "Validating hostname: $Hostname"

    try {
        $null = [System.Net.Dns]::GetHostEntry($Hostname)
        Write-Verbose "Hostname '$Hostname' is valid and reachable"
        return $true
    }
    catch {
        Write-Verbose "Hostname '$Hostname' could not be resolved: $($_.Exception.Message)"
        return $false
    }
}
