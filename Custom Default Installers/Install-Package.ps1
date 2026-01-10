# Install-Package.ps1
# Universal installer that auto-detects package type

function Install-Package {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({ Test-Path $_ -PathType Leaf })]
        [string]$Path,

        [Parameter()]
        [string[]]$Arguments,

        [Parameter()]
        [switch]$Silent,

        [Parameter()]
        [string]$LogPath,

        [Parameter()]
        [int]$Timeout = 3600
    )

    $extension = [System.IO.Path]::GetExtension($Path).ToLower()

    switch ($extension) {
        '.msi' {
            $params = @{
                Path    = $Path
                Timeout = $Timeout
            }
            if ($Silent) { $params['Quiet'] = $true }
            if ($LogPath) { $params['LogPath'] = $LogPath }
            if ($Arguments) { $params['Arguments'] = $Arguments }

            return Install-MsiPackage @params
        }

        '.exe' {
            $params = @{
                Path    = $Path
                Timeout = $Timeout
            }
            if ($Silent) { $params['Silent'] = $true }
            if ($Arguments) { $params['Arguments'] = $Arguments }

            return Install-ExePackage @params
        }

        { $_ -in @('.msix', '.msixbundle', '.appx', '.appxbundle') } {
            $params = @{
                Path = $Path
            }

            return Install-MsixPackage @params
        }

        default {
            throw "Unsupported installer type: $extension. Supported types: .msi, .exe, .msix, .msixbundle, .appx, .appxbundle"
        }
    }
}
