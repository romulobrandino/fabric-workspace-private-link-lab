[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [guid]$WorkspaceId,

    [guid]$TenantId,

    [string]$SqlEndpoint,

    [ValidateRange(1, 60)]
    [int]$TimeoutSeconds = 5,

    [switch]$SkipPrivateAddressCheck
)

$ErrorActionPreference = 'Stop'

function Test-PrivateIpAddress {
    param(
        [Parameter(Mandatory)]
        [System.Net.IPAddress]$Address
    )

    if ($Address.AddressFamily -eq [System.Net.Sockets.AddressFamily]::InterNetworkV6) {
        $bytes = $Address.GetAddressBytes()
        return (($bytes[0] -band 0xFE) -eq 0xFC) -or $Address.IsIPv6LinkLocal
    }

    $octets = $Address.GetAddressBytes()
    return (
        $octets[0] -eq 10 -or
        ($octets[0] -eq 172 -and $octets[1] -ge 16 -and $octets[1] -le 31) -or
        ($octets[0] -eq 192 -and $octets[1] -eq 168)
    )
}

function Test-TcpPort {
    param(
        [Parameter(Mandatory)]
        [string]$HostName,

        [Parameter(Mandatory)]
        [int]$Port,

        [Parameter(Mandatory)]
        [int]$Timeout
    )

    $client = [System.Net.Sockets.TcpClient]::new()
    try {
        $task = $client.ConnectAsync($HostName, $Port)
        if (-not $task.Wait([TimeSpan]::FromSeconds($Timeout))) {
            return $false
        }

        return $client.Connected
    }
    catch {
        return $false
    }
    finally {
        $client.Dispose()
    }
}

$fqdnScript = Join-Path $PSScriptRoot 'Get-FabricWorkspaceFqdns.ps1'
$endpointParameters = @{
    WorkspaceId = $WorkspaceId
}

if ($PSBoundParameters.ContainsKey('TenantId')) {
    $endpointParameters.TenantId = $TenantId
}

if ($SqlEndpoint) {
    $endpointParameters.SqlEndpoint = $SqlEndpoint
}

$endpoints = & $fqdnScript @endpointParameters
$results = [System.Collections.Generic.List[object]]::new()

foreach ($endpoint in $endpoints) {
    $addresses = @()
    $dnsError = $null

    try {
        $addresses = [System.Net.Dns]::GetHostAddresses($endpoint.Fqdn)
    }
    catch {
        $dnsError = $_.Exception.Message
    }

    $privateResolution = $false
    if ($addresses.Count -gt 0) {
        $privateResolution = @(
            $addresses | Where-Object { Test-PrivateIpAddress -Address $_ }
        ).Count -eq $addresses.Count
    }

    $tcpConnected = $false
    if ($addresses.Count -gt 0) {
        $tcpConnected = Test-TcpPort `
            -HostName $endpoint.Fqdn `
            -Port $endpoint.Port `
            -Timeout $TimeoutSeconds
    }

    $passed = $tcpConnected -and (
        $SkipPrivateAddressCheck -or $privateResolution
    )

    $results.Add([pscustomobject]@{
        Endpoint          = $endpoint.Endpoint
        Fqdn              = $endpoint.Fqdn
        Addresses         = ($addresses.IPAddressToString -join ', ')
        PrivateResolution = $privateResolution
        Port              = $endpoint.Port
        TcpConnected      = $tcpConnected
        Passed            = $passed
        DnsError          = $dnsError
    })
}

$results | Format-Table -AutoSize

$failed = @($results | Where-Object { -not $_.Passed })
if ($failed.Count -gt 0) {
    Write-Error "$($failed.Count) endpoint test(s) failed. Review DNS, endpoint approval, routing, proxy behavior, and port access."
    exit 1
}

Write-Host 'All requested Fabric private connectivity tests passed.'
