<#
.SYNOPSIS
    Tests database connectivity.
.DESCRIPTION
    Attempts to connect to the specified database server and returns true
    if successful. Supports SQL Server with architecture for MySQL and
    PostgreSQL.
.PARAMETER ConnectionString
    Database connection string.
.PARAMETER DatabaseType
    Type of database: 'SQLServer', 'MySQL', or 'PostgreSQL'
.OUTPUTS
    [bool] True if connection succeeds, False otherwise.
.EXAMPLE
    Test-DatabaseConnection -ConnectionString "Server=localhost;Database=MyDB;Integrated Security=True" -DatabaseType "SQLServer"
.EXAMPLE
    $connString = "Server=dbserver;Database=PingNetworks;User Id=sa;Password=P@ssw0rd;"
    if (Test-DatabaseConnection -ConnectionString $connString -DatabaseType "SQLServer") {
        Write-Host "Database is accessible"
    }
.NOTES
    Source: Ping-Networks project
    MySQL requires MySQL.Data.dll, PostgreSQL requires Npgsql.dll
#>
function Test-DatabaseConnection {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ConnectionString,

        [Parameter(Mandatory = $true)]
        [ValidateSet('SQLServer', 'MySQL', 'PostgreSQL')]
        [string]$DatabaseType
    )

    try {
        switch ($DatabaseType) {
            'SQLServer' {
                $connection = New-Object System.Data.SqlClient.SqlConnection($ConnectionString)
                $connection.Open()
                $connection.Close()
                return $true
            }
            'MySQL' {
                Write-Warning "MySQL support requires MySQL Connector/NET to be installed."
                return $false
            }
            'PostgreSQL' {
                Write-Warning "PostgreSQL support requires Npgsql to be installed."
                return $false
            }
        }
    }
    catch {
        Write-Error "Database connection failed: $($_.Exception.Message)"
        return $false
    }
}
