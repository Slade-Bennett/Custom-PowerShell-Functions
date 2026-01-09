<#
.SYNOPSIS
    Displays a progress bar with optional ETA calculation.
.DESCRIPTION
    Wrapper around Write-Progress that calculates and displays ETA (estimated
    time remaining) based on the current progress and elapsed time.
.PARAMETER Activity
    Description of the activity being performed.
.PARAMETER Status
    Current status message.
.PARAMETER CurrentItem
    Current item number being processed.
.PARAMETER TotalItems
    Total number of items to process.
.PARAMETER StartTime
    DateTime when the operation started (for ETA calculation).
.PARAMETER Id
    Progress bar ID (for nested progress bars). Defaults to 1.
.PARAMETER ParentId
    Parent progress bar ID (for nested progress bars). Defaults to -1.
.PARAMETER Completed
    Mark the progress bar as completed and remove it.
.EXAMPLE
    $startTime = Get-Date
    $items = 1..100
    foreach ($i in $items) {
        Show-Progress -Activity "Processing" -CurrentItem $i -TotalItems 100 -StartTime $startTime
        Start-Sleep -Milliseconds 50
    }
    Show-Progress -Activity "Processing" -Completed
.NOTES
    Utility function for consistent progress display across scripts.
#>
function Show-Progress {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Activity,

        [Parameter(Mandatory = $false)]
        [string]$Status,

        [Parameter(Mandatory = $false)]
        [int]$CurrentItem,

        [Parameter(Mandatory = $false)]
        [int]$TotalItems,

        [Parameter(Mandatory = $false)]
        [datetime]$StartTime,

        [Parameter(Mandatory = $false)]
        [int]$Id = 1,

        [Parameter(Mandatory = $false)]
        [int]$ParentId = -1,

        [Parameter(Mandatory = $false)]
        [switch]$Completed
    )

    if ($Completed) {
        Write-Progress -Id $Id -Activity $Activity -Completed
        return
    }

    # Calculate percent complete
    $percentComplete = if ($TotalItems -gt 0) {
        [math]::Min(100, [math]::Round(($CurrentItem / $TotalItems) * 100, 0))
    } else { 0 }

    # Calculate ETA if start time provided
    $etaString = ""
    if ($StartTime -and $CurrentItem -gt 0) {
        $elapsedTime = (Get-Date) - $StartTime
        $elapsedSeconds = $elapsedTime.TotalSeconds

        $itemsPerSecond = $CurrentItem / $elapsedSeconds
        $remainingItems = $TotalItems - $CurrentItem

        if ($itemsPerSecond -gt 0) {
            $etaSeconds = [math]::Round($remainingItems / $itemsPerSecond)
            $etaTimeSpan = [TimeSpan]::FromSeconds($etaSeconds)
            $etaString = " | ETA: {0:D2}:{1:D2}:{2:D2}" -f $etaTimeSpan.Hours, $etaTimeSpan.Minutes, $etaTimeSpan.Seconds
        }
    }

    # Build status string
    $statusString = if ($Status) {
        "$Status$etaString"
    } else {
        "$CurrentItem of $TotalItems$etaString"
    }

    # Display progress
    $progressParams = @{
        Id = $Id
        Activity = $Activity
        Status = $statusString
        PercentComplete = $percentComplete
    }

    if ($ParentId -ge 0) {
        $progressParams.ParentId = $ParentId
    }

    Write-Progress @progressParams
}
