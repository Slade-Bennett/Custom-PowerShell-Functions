<#
.SYNOPSIS
    Initializes database schema with required tables.
.DESCRIPTION
    Creates the necessary tables in the database if they don't exist.
    Default tables created:
    - Scans: Metadata about each scan operation
    - ScanResults: Individual result entries

    This is a template that can be customized for different data schemas.
.PARAMETER ConnectionString
    Database connection string.
.PARAMETER DatabaseType
    Type of database: 'SQLServer', 'MySQL', or 'PostgreSQL'
.OUTPUTS
    None. Creates tables in the database.
.EXAMPLE
    Initialize-DatabaseSchema -ConnectionString "Server=localhost;Database=MyDB;Integrated Security=True" -DatabaseType "SQLServer"
.NOTES
    Source: Ping-Networks project
    Modify the CREATE TABLE statements for your specific schema needs.
#>
function Initialize-DatabaseSchema {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ConnectionString,

        [Parameter(Mandatory = $true)]
        [ValidateSet('SQLServer', 'MySQL', 'PostgreSQL')]
        [string]$DatabaseType
    )

    Write-Verbose "Initializing database schema for $DatabaseType"

    try {
        $connection = New-Object System.Data.SqlClient.SqlConnection($ConnectionString)
        $connection.Open()

        # Create Scans table
        $createScansTable = @"
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[Scans]') AND type in (N'U'))
BEGIN
    CREATE TABLE [dbo].[Scans] (
        [ScanId] INT IDENTITY(1,1) PRIMARY KEY,
        [ScanDate] DATETIME NOT NULL,
        [ScanStartTime] DATETIME NULL,
        [ScanEndTime] DATETIME NULL,
        [Duration] VARCHAR(50) NULL,
        [NetworkCount] INT NOT NULL,
        [TotalHostsScanned] INT NOT NULL,
        [TotalHostsReachable] INT NOT NULL,
        [TotalHostsUnreachable] INT NOT NULL,
        [InputFile] VARCHAR(500) NULL,
        [OutputDirectory] VARCHAR(500) NULL,
        [Throttle] INT NULL,
        [CreatedDate] DATETIME DEFAULT GETDATE()
    )
END
"@

        $command = $connection.CreateCommand()
        $command.CommandText = $createScansTable
        $command.ExecuteNonQuery() | Out-Null
        Write-Verbose "Scans table created or already exists"

        # Create ScanResults table
        $createResultsTable = @"
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'[dbo].[ScanResults]') AND type in (N'U'))
BEGIN
    CREATE TABLE [dbo].[ScanResults] (
        [ResultId] INT IDENTITY(1,1) PRIMARY KEY,
        [ScanId] INT NOT NULL,
        [Network] VARCHAR(100) NOT NULL,
        [Host] VARCHAR(50) NOT NULL,
        [Status] VARCHAR(20) NOT NULL,
        [Hostname] VARCHAR(255) NULL,
        [ResponseTimeMin] INT NULL,
        [ResponseTimeMax] INT NULL,
        [ResponseTimeAvg] INT NULL,
        [PacketLoss] DECIMAL(5,2) NULL,
        [PingsSent] INT NULL,
        [PingsReceived] INT NULL,
        [CreatedDate] DATETIME DEFAULT GETDATE(),
        FOREIGN KEY ([ScanId]) REFERENCES [dbo].[Scans]([ScanId])
    )
    CREATE INDEX IX_ScanResults_ScanId ON [dbo].[ScanResults]([ScanId])
    CREATE INDEX IX_ScanResults_Network ON [dbo].[ScanResults]([Network])
    CREATE INDEX IX_ScanResults_Status ON [dbo].[ScanResults]([Status])
END
"@

        $command.CommandText = $createResultsTable
        $command.ExecuteNonQuery() | Out-Null
        Write-Verbose "ScanResults table created or already exists"

        $connection.Close()
        Write-Host "Database schema initialized successfully" -ForegroundColor Green
    }
    catch {
        Write-Error "Failed to initialize database schema: $($_.Exception.Message)"
        throw
    }
}
