<#
.SYNOPSIS
    Suspends BitLocker protection for a specified number of reboots.
.DESCRIPTION
    Suspends BitLocker encryption on all protected volumes for a specified
    number of reboots. Useful before BIOS updates, hardware changes, or
    other operations that would trigger BitLocker recovery.

    Works with both local and remote computers.
.PARAMETER ComputerName
    The hostname of the computer. Defaults to local computer.
.PARAMETER RebootCount
    Number of reboots to suspend protection for (1-15).
.OUTPUTS
    [bool] True if suspension was successful, False otherwise.
.EXAMPLE
    Suspend-BitLockerProtection -RebootCount 2
    # Suspends BitLocker on local computer for 2 reboots
.EXAMPLE
    Suspend-BitLockerProtection -ComputerName "WORKSTATION01" -RebootCount 1
    # Suspends BitLocker on remote computer for 1 reboot
.NOTES
    Source: BitlockerScript project
    Requires administrator privileges and BitLocker to be enabled.
#>
function Suspend-BitLockerProtection {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$ComputerName = $env:COMPUTERNAME,

        [Parameter(Mandatory = $true)]
        [ValidateRange(1, 15)]
        [int]$RebootCount
    )

    Write-Verbose "Attempting to suspend BitLocker on $ComputerName for $RebootCount reboot(s)"

    try {
        # Get BitLocker volumes
        if ($ComputerName -eq $env:COMPUTERNAME) {
            $volumes = Get-BitLockerVolume -ErrorAction Stop
        }
        else {
            $volumes = Invoke-Command -ComputerName $ComputerName -ScriptBlock {
                Get-BitLockerVolume
            } -ErrorAction Stop
        }

        $suspended = $false

        foreach ($volume in $volumes) {
            if ($volume.ProtectionStatus -eq 'On') {
                Write-Verbose "Processing volume: $($volume.MountPoint)"

                if ($ComputerName -eq $env:COMPUTERNAME) {
                    Suspend-BitLocker -MountPoint $volume.MountPoint -RebootCount $RebootCount -ErrorAction Stop
                }
                else {
                    Invoke-Command -ComputerName $ComputerName -ScriptBlock {
                        param($mountPoint, $rebootCount)
                        Suspend-BitLocker -MountPoint $mountPoint -RebootCount $rebootCount
                    } -ArgumentList $volume.MountPoint, $RebootCount -ErrorAction Stop
                }

                Write-Verbose "Successfully suspended BitLocker on volume $($volume.MountPoint)"
                $suspended = $true
            }
            else {
                Write-Verbose "BitLocker is not active on volume $($volume.MountPoint), skipping"
            }
        }

        if (-not $suspended) {
            Write-Warning "No active BitLocker volumes found to suspend"
            return $false
        }

        return $true
    }
    catch {
        Write-Error "Failed to suspend BitLocker: $($_.Exception.Message)"
        return $false
    }
}
