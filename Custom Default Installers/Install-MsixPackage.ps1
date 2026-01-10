# Install-MsixPackage.ps1
# Default installer script for MSIX/APPX packages

function Install-MsixPackage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({ Test-Path $_ -PathType Leaf })]
        [string]$Path,

        [Parameter()]
        [switch]$AllUsers,

        [Parameter()]
        [switch]$ForceApplicationShutdown,

        [Parameter()]
        [switch]$ForceUpdateFromAnyVersion
    )

    $extension = [System.IO.Path]::GetExtension($Path).ToLower()

    if ($extension -notin @('.msix', '.msixbundle', '.appx', '.appxbundle')) {
        throw "Invalid package type. Expected .msix, .msixbundle, .appx, or .appxbundle"
    }

    $params = @{
        Path = $Path
    }

    if ($ForceApplicationShutdown) {
        $params['ForceApplicationShutdown'] = $true
    }

    if ($ForceUpdateFromAnyVersion) {
        $params['ForceUpdateFromAnyVersion'] = $true
    }

    try {
        if ($AllUsers) {
            Add-AppxProvisionedPackage -Online -PackagePath $Path -SkipLicense -ErrorAction Stop
        }
        else {
            Add-AppxPackage @params -ErrorAction Stop
        }

        $result = [PSCustomObject]@{
            Success     = $true
            ExitCode    = 0
            NeedsReboot = $false
        }
    }
    catch {
        $result = [PSCustomObject]@{
            Success     = $false
            ExitCode    = 1
            Error       = $_.Exception.Message
            NeedsReboot = $false
        }
    }

    return $result
}
