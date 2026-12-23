#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$ConfigPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Host.Name -ne 'ConsoleHost' -or [Console]::IsInputRedirected -or -not [Environment]::UserInteractive) {
    throw 'Run this export manually in an interactive Windows PowerShell console.'
}

if (-not (Test-Path -LiteralPath $ConfigPath -PathType Leaf)) {
    throw "Local export profile was not found at $ConfigPath."
}

$config = Import-PowerShellDataFile -LiteralPath $ConfigPath
$server = $config['Server']
$databaseName = $config['DatabaseName']
$targetDirectory = $config['TargetDirectory']
$dacFxDirectory = $config['DacFxDirectory']

if ([string]::IsNullOrWhiteSpace($server) -or $server -eq '<SQL_SERVER>') {
    throw 'Set Server to the SQL Server address used over the VPN.'
}

if ([string]::IsNullOrWhiteSpace($databaseName) -or $databaseName.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0) {
    throw 'Set DatabaseName to a name that can also be used in a Windows filename.'
}

if ([string]::IsNullOrWhiteSpace($targetDirectory) -or [string]::IsNullOrWhiteSpace($dacFxDirectory)) {
    throw 'Set TargetDirectory and DacFxDirectory in the local configuration.'
}

$trustServerCertificate = $config['TrustServerCertificate']
if ($trustServerCertificate -isnot [bool]) {
    throw 'Set TrustServerCertificate to $true or $false in the local configuration.'
}

$dacAssembly = Join-Path $dacFxDirectory 'Microsoft.SqlServer.Dac.dll'
if (-not (Test-Path -LiteralPath $dacAssembly -PathType Leaf)) {
    throw "Microsoft.SqlServer.Dac.dll was not found in $dacFxDirectory."
}

$dacAssembly = (Get-Item -LiteralPath $dacAssembly).FullName
$dacFx = [Reflection.Assembly]::LoadFrom($dacAssembly)
if ($dacFx.Location -ne $dacAssembly) {
    throw 'A different DacFx installation is already loaded. Start a fresh PowerShell session.'
}

$targetFramework = $dacFx.GetCustomAttributesData() |
    Where-Object AttributeType -eq ([Runtime.Versioning.TargetFrameworkAttribute]) |
    Select-Object -First 1

if ($null -ne $targetFramework) {
    $framework = [Runtime.Versioning.FrameworkName]::new([string]$targetFramework.ConstructorArguments[0].Value)
    if ($PSVersionTable.PSEdition -eq 'Core') {
        if ($framework.Identifier -eq '.NETFramework') {
            throw 'Set DacFxDirectory to the modern .NET SqlPackage folder when using PowerShell 7. The .NET Framework package requires Windows PowerShell 5.1.'
        }

        if ($framework.Identifier -eq '.NETCoreApp' -and [Environment]::Version -lt $framework.Version) {
            throw "The configured DacFx requires .NET $($framework.Version). Use a PowerShell 7 release with that .NET runtime."
        }
    }
    elseif ($framework.Identifier -ne '.NETFramework') {
        throw 'Open PowerShell 7 (pwsh.exe) to use the configured modern .NET DacFx package.'
    }
}

$sqlUserVariable = $config['SqlUserEnvironmentVariable']
$sqlPasswordVariable = $config['SqlPasswordEnvironmentVariable']
if ([string]::IsNullOrWhiteSpace($sqlUserVariable) -or [string]::IsNullOrWhiteSpace($sqlPasswordVariable)) {
    throw 'Set SqlUserEnvironmentVariable and SqlPasswordEnvironmentVariable to the names of local credential variables.'
}

$sqlUser = [Environment]::GetEnvironmentVariable($sqlUserVariable, 'Process')
if ([string]::IsNullOrWhiteSpace($sqlUser)) {
    $sqlUser = Read-Host "SQL user for $server"
    if ([string]::IsNullOrWhiteSpace($sqlUser)) {
        throw 'A SQL user is required.'
    }
}

$connection = [System.Data.Common.DbConnectionStringBuilder]::new()
$connection['Data Source'] = $server
$connection['Initial Catalog'] = $databaseName
$connection['User ID'] = [string]$sqlUser
$connection['Encrypt'] = $true
$connection['TrustServerCertificate'] = $trustServerCertificate
$connection['Persist Security Info'] = $false

$securePassword = $null
try {
    $passwordFromEnvironment = [Environment]::GetEnvironmentVariable($sqlPasswordVariable, 'Process')
    if ([string]::IsNullOrEmpty($passwordFromEnvironment)) {
        $securePassword = Read-Host "SQL password for $sqlUser on $server" -AsSecureString
        if ($securePassword.Length -eq 0) {
            throw 'A SQL password is required.'
        }

        $connection['Password'] = [System.Net.NetworkCredential]::new('', $securePassword).Password
    }
    else {
        $connection['Password'] = $passwordFromEnvironment
    }

    $dacServices = [Microsoft.SqlServer.Dac.DacServices]::new($connection.ConnectionString)
}
finally {
    $passwordFromEnvironment = $null
    $connection.Clear()
    if ($null -ne $securePassword) {
        $securePassword.Dispose()
    }
}

[void][IO.Directory]::CreateDirectory($targetDirectory)
$timestamp = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'
$targetFile = Join-Path $targetDirectory "${databaseName}_${timestamp}.bacpac"
$temporaryFile = "$targetFile.$([guid]::NewGuid().ToString('N')).partial"

Write-Host "Exporting $databaseName from $server to $targetFile"
try {
    $stream = [IO.File]::Open($temporaryFile, [IO.FileMode]::CreateNew, [IO.FileAccess]::ReadWrite)
    try {
        $dacServices.ExportBacpac($stream, $databaseName, $null, $null)
    }
    finally {
        $stream.Dispose()
    }

    [IO.File]::Move($temporaryFile, $targetFile)
    Write-Output $targetFile
}
finally {
    if ([IO.File]::Exists($temporaryFile)) {
        Remove-Item -LiteralPath $temporaryFile -ErrorAction Continue
    }
}
