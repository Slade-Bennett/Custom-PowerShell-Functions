<#
.SYNOPSIS
    Tests if remote PowerShell connection (WinRM) is available.
.DESCRIPTION
    Tests if Windows Remote Management (WinRM) is enabled and accessible
    on a remote computer. This is required for Invoke-Command, Enter-PSSession,
    and other remote PowerShell operations.
.PARAMETER ComputerName
    The hostname or IP address of the target computer.
.OUTPUTS
    [bool] True if WinRM is accessible, False otherwise.
.EXAMPLE
    Test-RemoteConnection -ComputerName "SERVER01"
    # Returns $true if WinRM is accessible
.EXAMPLE
    if (Test-RemoteConnection -ComputerName $target) {
        Invoke-Command -ComputerName $target -ScriptBlock { Get-Process }
    }
.NOTES
    Source: BitlockerScript project
    Skips check for local computer (always returns $true).
    Uses Test-WSMan cmdlet for validation.
#>
function Test-RemoteConnection {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ComputerName
    )

    # Skip check for local computer
    if ($ComputerName -eq $env:COMPUTERNAME) {
        return $true
    }

    Write-Verbose "Testing remote connection to $ComputerName"

    try {
        $null = Test-WSMan -ComputerName $ComputerName -ErrorAction Stop
        Write-Verbose "Remote connection to $ComputerName is available"
        return $true
    }
    catch {
        Write-Verbose "Remote connection to $ComputerName failed: $($_.Exception.Message)"
        Write-Verbose "Ensure WinRM is enabled on the remote computer"
        return $false
    }
}
