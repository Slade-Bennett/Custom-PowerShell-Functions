<#
.SYNOPSIS
    Checks if the system has a pending reboot.
.DESCRIPTION
    Checks various registry keys to determine if Windows has a pending
    reboot from Windows Update, Component Based Servicing, or other sources.
    Supports both local and remote computers.
.PARAMETER ComputerName
    The hostname of the computer to check. Defaults to local computer.
.OUTPUTS
    [bool] True if a reboot is pending, False otherwise.
.EXAMPLE
    if (Test-PendingReboot) {
        Write-Warning "System has a pending reboot"
    }
.EXAMPLE
    Test-PendingReboot -ComputerName "SERVER01"
    # Check remote computer for pending reboot
.NOTES
    Source: BitlockerScript project
    Checks Component Based Servicing and Windows Update registry keys.
#>
function Test-PendingReboot {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$ComputerName = $env:COMPUTERNAME
    )

    Write-Verbose "Checking for pending reboot on $ComputerName"

    try {
        if ($ComputerName -eq $env:COMPUTERNAME) {
            $cbsReboot = Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending"
            $wuReboot = Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired"
        }
        else {
            $cbsReboot = Invoke-Command -ComputerName $ComputerName -ScriptBlock {
                Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending"
            } -ErrorAction Stop
            $wuReboot = Invoke-Command -ComputerName $ComputerName -ScriptBlock {
                Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired"
            } -ErrorAction Stop
        }

        if ($cbsReboot -or $wuReboot) {
            Write-Verbose "Pending reboot detected on $ComputerName"
            return $true
        }
        else {
            Write-Verbose "No pending reboot on $ComputerName"
            return $false
        }
    }
    catch {
        Write-Verbose "Could not check pending reboot status: $($_.Exception.Message)"
        return $false
    }
}
