<#
.SYNOPSIS
    Writes a message to a log file and optionally to the console.
.DESCRIPTION
    Centralized logging function that writes timestamped messages to a log file
    and displays them on the console with color-coded output based on severity level.

    Log levels:
    - Info: White text, general information
    - Warning: Yellow text, potential issues
    - Error: Red text, errors and failures
    - Success: Green text, successful operations
.PARAMETER Message
    The message to log.
.PARAMETER Level
    The severity level: 'Info', 'Warning', 'Error', or 'Success'. Defaults to 'Info'.
.PARAMETER LogFile
    Path to the log file. If not specified, uses $script:LogFile variable.
.PARAMETER Silent
    Suppress console output, only write to log file.
.PARAMETER NoLogFile
    Skip writing to log file, only display on console.
.EXAMPLE
    Write-Log -Message "Starting process" -Level Info
.EXAMPLE
    Write-Log -Message "File not found" -Level Error
.EXAMPLE
    Write-Log -Message "Operation completed" -Level Success -LogFile "C:\Logs\app.log"
.NOTES
    Source: BitlockerScript project
    Log format: [yyyy-MM-dd HH:mm:ss] [Level] Message
#>
function Write-Log {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Message,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Info', 'Warning', 'Error', 'Success')]
        [string]$Level = 'Info',

        [Parameter(Mandatory = $false)]
        [string]$LogFile,

        [Parameter(Mandatory = $false)]
        [switch]$Silent,

        [Parameter(Mandatory = $false)]
        [switch]$NoLogFile
    )

    # Determine log file path
    $targetLogFile = if ($LogFile) { $LogFile } elseif ($script:LogFile) { $script:LogFile } else { $null }

    # Write to log file if available and not disabled
    if ($targetLogFile -and -not $NoLogFile) {
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        $logMessage = "[$timestamp] [$Level] $Message"
        Add-Content -Path $targetLogFile -Value $logMessage -ErrorAction SilentlyContinue
    }

    # Write to console with color coding (unless Silent)
    if (-not $Silent) {
        switch ($Level) {
            'Info'    { Write-Host $Message -ForegroundColor White }
            'Warning' { Write-Host $Message -ForegroundColor Yellow }
            'Error'   { Write-Host $Message -ForegroundColor Red }
            'Success' { Write-Host $Message -ForegroundColor Green }
        }
    }
}
