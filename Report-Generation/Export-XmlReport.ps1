<#
.SYNOPSIS
    Exports data results to XML format.
.DESCRIPTION
    Creates a well-structured XML file containing results and metadata.
    The XML output includes:
    - Root element with metadata attributes
    - Summary statistics element
    - Results collection with individual entries
    - Proper XML schema for easy parsing
.PARAMETER Results
    Array of result objects to export.
.PARAMETER OutputPath
    Full path where the XML file should be saved.
.PARAMETER ScanMetadata
    Optional hashtable with metadata (ScanDate, Duration, etc.)
.OUTPUTS
    None. Creates an XML file at the specified OutputPath.
.EXAMPLE
    $results = @(
        [PSCustomObject]@{Network="10.0.0.0/24"; Host="10.0.0.1"; Status="Reachable"; Hostname="router"}
    )
    Export-XmlReport -Results $results -OutputPath "C:\Reports\scan.xml"
.NOTES
    Source: Ping-Networks project
    Uses XmlWriter for proper XML formatting and encoding.
#>
function Export-XmlReport {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [array]$Results,

        [Parameter(Mandatory = $true)]
        [string]$OutputPath,

        [Parameter(Mandatory = $false)]
        [hashtable]$ScanMetadata = @{}
    )

    try {
        # Calculate summary statistics
        $totalHosts = $Results.Count
        $reachableHosts = ($Results | Where-Object { $_.Status -eq "Reachable" }).Count
        $unreachableHosts = $totalHosts - $reachableHosts
        $reachablePercent = if ($totalHosts -gt 0) { [math]::Round(($reachableHosts / $totalHosts) * 100, 2) } else { 0 }

        # Get unique networks
        $networks = ($Results | Select-Object -ExpandProperty Network -Unique -ErrorAction SilentlyContinue)
        $networkCount = if ($networks) { $networks.Count } else { 0 }

        # Extract metadata with defaults
        $scanDate = if ($ScanMetadata.ContainsKey('ScanDate')) { $ScanMetadata.ScanDate } else { Get-Date -Format "yyyy-MM-dd HH:mm:ss" }
        $duration = if ($ScanMetadata.ContainsKey('Duration')) { $ScanMetadata.Duration } else { "N/A" }

        # Create XML writer
        $xmlSettings = New-Object System.Xml.XmlWriterSettings
        $xmlSettings.Indent = $true
        $xmlSettings.IndentChars = "  "
        $xmlSettings.Encoding = [System.Text.Encoding]::UTF8

        $xmlWriter = [System.Xml.XmlWriter]::Create($OutputPath, $xmlSettings)

        $xmlWriter.WriteStartDocument()
        $xmlWriter.WriteStartElement("ScanReport")
        $xmlWriter.WriteAttributeString("ScanDate", $scanDate)
        $xmlWriter.WriteAttributeString("Duration", $duration)

        # Summary element
        $xmlWriter.WriteStartElement("Summary")
        $xmlWriter.WriteElementString("NetworksScanned", $networkCount.ToString())
        $xmlWriter.WriteElementString("TotalHosts", $totalHosts.ToString())
        $xmlWriter.WriteElementString("ReachableHosts", $reachableHosts.ToString())
        $xmlWriter.WriteElementString("UnreachableHosts", $unreachableHosts.ToString())
        $xmlWriter.WriteElementString("ReachablePercent", $reachablePercent.ToString())
        $xmlWriter.WriteEndElement()

        # Networks element
        $xmlWriter.WriteStartElement("Networks")
        foreach ($network in $networks) {
            $xmlWriter.WriteElementString("Network", $network)
        }
        $xmlWriter.WriteEndElement()

        # Results element
        $xmlWriter.WriteStartElement("Results")
        foreach ($result in $Results) {
            $xmlWriter.WriteStartElement("Host")
            $xmlWriter.WriteElementString("Network", $result.Network)
            $xmlWriter.WriteElementString("IPAddress", $result.Host)
            $xmlWriter.WriteElementString("Status", $result.Status)
            $xmlWriter.WriteElementString("Hostname", $result.Hostname)
            $xmlWriter.WriteEndElement()
        }
        $xmlWriter.WriteEndElement()

        $xmlWriter.WriteEndElement()
        $xmlWriter.WriteEndDocument()
        $xmlWriter.Flush()
        $xmlWriter.Close()

        Write-Verbose "XML report generated: $OutputPath"
    }
    catch {
        Write-Error "Failed to create XML report at '$OutputPath': $_"
    }
    finally {
        if ($xmlWriter) { $xmlWriter.Dispose() }
    }
}
