# Install-MsiPackage.ps1
# Default installer script for MSI packages

function Install-MsiPackage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({ Test-Path $_ -PathType Leaf })]
        [string]$Path,

        [Parameter()]
        [string]$LogPath,

        [Parameter()]
        [string[]]$Arguments,

        [Parameter()]
        [switch]$Passive,

        [Parameter()]
        [switch]$Quiet,

        [Parameter()]
        [int]$Timeout = 3600
    )

    $msiArgs = @('/i', "`"$Path`"")

    if ($Quiet) {
        $msiArgs += '/qn'
    }
    elseif ($Passive) {
        $msiArgs += '/passive'
    }

    $msiArgs += '/norestart'

    if ($LogPath) {
        $msiArgs += "/l*v `"$LogPath`""
    }
    else {
        $defaultLog = Join-Path $env:TEMP "$(Split-Path $Path -LeafBase)_install.log"
        $msiArgs += "/l*v `"$defaultLog`""
    }

    if ($Arguments) {
        $msiArgs += $Arguments
    }

    $process = Start-Process -FilePath 'msiexec.exe' -ArgumentList $msiArgs -Wait -PassThru -NoNewWindow

    $result = [PSCustomObject]@{
        ExitCode    = $process.ExitCode
        Success     = $process.ExitCode -eq 0 -or $process.ExitCode -eq 3010
        NeedsReboot = $process.ExitCode -eq 3010
        LogPath     = if ($LogPath) { $LogPath } else { $defaultLog }
    }

    return $result
}
