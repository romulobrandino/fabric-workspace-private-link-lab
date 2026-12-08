[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [guid]$WorkspaceId,

    [guid]$TenantId,

    [string]$SqlEndpoint
)

$workspaceGuid = $WorkspaceId.ToString('D').ToLowerInvariant()
$workspaceCompact = $WorkspaceId.ToString('N').ToLowerInvariant()
$prefix = $workspaceCompact.Substring(0, 2)

$endpoints = [System.Collections.Generic.List[object]]::new()

$workspaceEndpoints = [ordered]@{
    'Workspace API'     = "$workspaceCompact.z$prefix.w.api.fabric.microsoft.com"
    'Workspace cluster' = "$workspaceCompact.z$prefix.c.fabric.microsoft.com"
    'OneLake'           = "$workspaceCompact.z$prefix.onelake.fabric.microsoft.com"
    'OneLake DFS'       = "$workspaceCompact.z$prefix.dfs.fabric.microsoft.com"
    'OneLake Blob'      = "$workspaceCompact.z$prefix.blob.fabric.microsoft.com"
}

foreach ($entry in $workspaceEndpoints.GetEnumerator()) {
    $endpoints.Add([pscustomobject]@{
        Endpoint = $entry.Key
        Fqdn     = $entry.Value
        Port     = 443
        Source   = 'Constructed from workspace ID'
    })
}

if ($PSBoundParameters.ContainsKey('TenantId')) {
    $tenantGuid = $TenantId.ToString('D').ToLowerInvariant()
    $endpoints.Add([pscustomobject]@{
        Endpoint = 'Documented SQL hostname pattern'
        Fqdn     = "$tenantGuid-$workspaceGuid.z$prefix.datawarehouse.fabric.microsoft.com"
        Port     = 1433
        Source   = 'Constructed pattern; prefer the provider-supplied connection string'
    })
}

if ($SqlEndpoint) {
    $normalizedSqlEndpoint = $SqlEndpoint.Trim()
    $normalizedSqlEndpoint = $normalizedSqlEndpoint -replace '^tcp:', ''
    $normalizedSqlEndpoint = $normalizedSqlEndpoint -replace ',\d+$', ''
    $normalizedSqlEndpoint = $normalizedSqlEndpoint -replace '^https?://', ''
    $normalizedSqlEndpoint = $normalizedSqlEndpoint.TrimEnd('/')

    $endpoints.Add([pscustomobject]@{
        Endpoint = 'Provider-supplied SQL endpoint'
        Fqdn     = $normalizedSqlEndpoint
        Port     = 1433
        Source   = 'Provider supplied'
    })
}

$endpoints
