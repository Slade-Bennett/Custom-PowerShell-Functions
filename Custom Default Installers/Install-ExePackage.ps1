# Install-ExePackage.ps1
# Default installer script for EXE packages

function Install-ExePackage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({ Test-Path $_ -PathType Leaf })]
        [string]$Path,

        [Parameter()]
        [string[]]$Arguments,

        [Parameter()]
        [ValidateSet('InstallShield', 'NSIS', 'InnoSetup', 'Custom')]
        [string]$InstallerType = 'Custom',

        [Parameter()]
        [switch]$Silent,

        [Parameter()]
        [int]$Timeout = 3600,

        [Parameter()]
        [int[]]$SuccessExitCodes = @(0, 3010)
    )

    $exeArgs = @()

    if ($Silent -and -not $Arguments) {
        switch ($InstallerType) {
            'InstallShield' {
                $exeArgs = @('/s', '/v"/qn REBOOT=ReallySuppress"')
            }
            'NSIS' {
                $exeArgs = @('/S')
            }
            'InnoSetup' {
                $exeArgs = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART')
            }
            'Custom' {
                $exeArgs = @('/S', '/silent', '/quiet')
            }
        }
    }

    if ($Arguments) {
        $exeArgs = $Arguments
    }

    $processParams = @{
        FilePath    = $Path
        Wait        = $true
        PassThru    = $true
        NoNewWindow = $true
    }

    if ($exeArgs.Count -gt 0) {
        $processParams['ArgumentList'] = $exeArgs
    }

    $process = Start-Process @processParams

    $result = [PSCustomObject]@{
        ExitCode    = $process.ExitCode
        Success     = $process.ExitCode -in $SuccessExitCodes
        NeedsReboot = $process.ExitCode -eq 3010
    }

    return $result
}
