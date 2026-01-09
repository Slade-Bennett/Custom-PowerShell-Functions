<#
.SYNOPSIS
    Checks if BitLocker is available on the target system.
.DESCRIPTION
    Verifies if BitLocker cmdlets are available and accessible on the target
    computer. Works with both local and remote systems.
.PARAMETER ComputerName
    The hostname of the computer to check. Defaults to local computer.
.OUTPUTS
    [bool] True if BitLocker is available, False otherwise.
.EXAMPLE
    if (Test-BitLockerCapability) {
        Write-Host "BitLocker is available"
    }
.EXAMPLE
    Test-BitLockerCapability -ComputerName "WORKSTATION01"
    # Check if BitLocker is available on remote computer
.NOTES
    Source: BitlockerScript project
    Requires Windows 8/Server 2012 or later for BitLocker support.
#>
function Test-BitLockerCapability {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$ComputerName = $env:COMPUTERNAME
    )

    Write-Verbose "Checking BitLocker capability on $ComputerName"

    try {
        if ($ComputerName -eq $env:COMPUTERNAME) {
            $null = Get-BitLockerVolume -ErrorAction Stop
        }
        else {
            $null = Invoke-Command -ComputerName $ComputerName -ScriptBlock {
                Get-BitLockerVolume
            } -ErrorAction Stop
        }

        Write-Verbose "BitLocker is available on $ComputerName"
        return $true
    }
    catch {
        Write-Verbose "BitLocker is not available on $ComputerName`: $($_.Exception.Message)"
        return $false
    }
}
