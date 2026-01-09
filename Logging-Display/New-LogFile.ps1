<#
.SYNOPSIS
    Creates a new timestamped log file.
.DESCRIPTION
    Creates a new log file with a timestamp in the filename. Returns the full
    path to the log file which can be stored in $script:LogFile for use with
    Write-Log function.
.PARAMETER LogDirectory
    Directory where the log file will be created. Defaults to user's Documents folder.
.PARAMETER Prefix
    Prefix for the log filename. Defaults to "Log".
.PARAMETER Extension
    File extension. Defaults to ".log".
.OUTPUTS
    [string] Full path to the created log file.
.EXAMPLE
    $script:LogFile = New-LogFile -Prefix "NetworkScan"
    # Creates: C:\Users\Name\Documents\NetworkScan_20240115_143022.log
.EXAMPLE
    $logPath = New-LogFile -LogDirectory "C:\Logs" -Prefix "Backup"
    Write-Log -Message "Starting backup" -LogFile $logPath
.NOTES
    Companion function to Write-Log.
#>
function New-LogFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $false)]
        [string]$LogDirectory = [Environment]::GetFolderPath('MyDocuments'),

        [Parameter(Mandatory = $false)]
        [string]$Prefix = "Log",

        [Parameter(Mandatory = $false)]
        [string]$Extension = ".log"
    )

    # Ensure directory exists
    if (-not (Test-Path $LogDirectory)) {
        New-Item -Path $LogDirectory -ItemType Directory -Force | Out-Null
    }

    # Generate timestamped filename
    $timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $fileName = "${Prefix}_${timestamp}${Extension}"
    $logPath = Join-Path -Path $LogDirectory -ChildPath $fileName

    # Create empty log file
    New-Item -Path $logPath -ItemType File -Force | Out-Null

    Write-Verbose "Created log file: $logPath"
    return $logPath
}
