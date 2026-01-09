<#
.SYNOPSIS
    Checks if the current user has administrator privileges.
.DESCRIPTION
    Verifies if the current PowerShell session is running with elevated
    (administrator) privileges. Useful for scripts that require admin rights.
.OUTPUTS
    [bool] True if running as administrator, False otherwise.
.EXAMPLE
    if (Test-Administrator) {
        Write-Host "Running as administrator"
    } else {
        Write-Host "Please run as administrator"
        exit 1
    }
.EXAMPLE
    # Use at script start to enforce admin requirement
    if (-not (Test-Administrator)) {
        Write-Error "This script requires administrator privileges"
        exit 1
    }
.NOTES
    Source: BitlockerScript project
    Uses Windows Security Principal to check role membership.
#>
function Test-Administrator {
    [CmdletBinding()]
    param()

    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}
