[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [string]$PrivateEndpointResourceGroup,

    [Parameter(Mandatory)]
    [string]$PrivateEndpointName,

    [string]$PrivateEndpointSubscriptionId,

    [Parameter(Mandatory)]
    [string]$PrivateDnsZoneResourceGroup,

    [string]$PrivateDnsZoneSubscriptionId,

    [string]$PrivateDnsZoneName = 'privatelink.fabric.microsoft.com',

    [ValidateRange(30, 86400)]
    [int]$Ttl = 300,

    [switch]$Apply
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Command az -ErrorAction SilentlyContinue)) {
    throw 'Azure CLI was not found. Install Azure CLI and authenticate before running this script.'
}

$privateEndpointSubscriptionArguments = @()
if ($PrivateEndpointSubscriptionId) {
    $privateEndpointSubscriptionArguments = @(
        '--subscription'
        $PrivateEndpointSubscriptionId
    )
}

$privateDnsZoneSubscriptionArguments = @()
if ($PrivateDnsZoneSubscriptionId) {
    $privateDnsZoneSubscriptionArguments = @(
        '--subscription'
        $PrivateDnsZoneSubscriptionId
    )
}

$zoneShowArguments = @(
    'network'
    'private-dns'
    'zone'
    'show'
    '--resource-group'
    $PrivateDnsZoneResourceGroup
    '--name'
    $PrivateDnsZoneName
) + $privateDnsZoneSubscriptionArguments + @(
    '--output'
    'json'
)

$zoneJson = & az @zoneShowArguments

if ($LASTEXITCODE -ne 0) {
    throw "Private DNS zone '$PrivateDnsZoneName' was not found in resource group '$PrivateDnsZoneResourceGroup'."
}

$privateEndpointShowArguments = @(
    'network'
    'private-endpoint'
    'show'
    '--resource-group'
    $PrivateEndpointResourceGroup
    '--name'
    $PrivateEndpointName
) + $privateEndpointSubscriptionArguments + @(
    '--query'
    'customDnsConfigs'
    '--output'
    'json'
)

$configJson = & az @privateEndpointShowArguments

if ($LASTEXITCODE -ne 0) {
    throw "Unable to read private endpoint '$PrivateEndpointName'."
}

$configs = @($configJson | ConvertFrom-Json)
if ($configs.Count -eq 0) {
    throw 'The private endpoint has no custom DNS configuration. Confirm that the provider approved the connection and retry.'
}

$plannedRecords = [System.Collections.Generic.List[object]]::new()

foreach ($config in $configs) {
    $fqdn = [string]$config.fqdn
    $ipAddresses = @($config.ipAddresses)

    if (-not $fqdn -or $ipAddresses.Count -eq 0) {
        continue
    }

    $normalizedFqdn = $fqdn.TrimEnd('.').ToLowerInvariant()
    $publicSuffix = '.fabric.microsoft.com'
    $privateSuffix = ".$PrivateDnsZoneName"

    if ($normalizedFqdn.EndsWith($privateSuffix)) {
        $recordName = $normalizedFqdn.Substring(
            0,
            $normalizedFqdn.Length - $privateSuffix.Length
        )
    }
    elseif ($normalizedFqdn.EndsWith($publicSuffix)) {
        $recordName = $normalizedFqdn.Substring(
            0,
            $normalizedFqdn.Length - $publicSuffix.Length
        )
    }
    else {
        Write-Warning "Skipping unsupported DNS suffix: $normalizedFqdn"
        continue
    }

    foreach ($ipAddress in $ipAddresses) {
        $plannedRecords.Add([pscustomobject]@{
            RecordName = $recordName
            IpAddress  = [string]$ipAddress
            SourceFqdn = $normalizedFqdn
        })
    }
}

if ($plannedRecords.Count -eq 0) {
    throw 'No Fabric DNS A records were derived from the private endpoint configuration.'
}

$plannedRecords | Sort-Object RecordName, IpAddress | Format-Table -AutoSize

if (-not $Apply) {
    Write-Host 'Dry run only. Re-run with -Apply to create missing A records.'
    return
}

$groupedRecords = $plannedRecords | Group-Object RecordName
foreach ($group in $groupedRecords) {
    $recordName = $group.Name

    if ($PSCmdlet.ShouldProcess(
        "$recordName.$PrivateDnsZoneName",
        'Create or update Fabric private DNS A record'
    )) {
        $recordCreateArguments = @(
            'network'
            'private-dns'
            'record-set'
            'a'
            'create'
            '--resource-group'
            $PrivateDnsZoneResourceGroup
            '--zone-name'
            $PrivateDnsZoneName
            '--name'
            $recordName
            '--ttl'
            $Ttl
        ) + $privateDnsZoneSubscriptionArguments + @(
            '--output'
            'none'
        )

        & az @recordCreateArguments

        if ($LASTEXITCODE -ne 0) {
            throw "Failed to create or update record set '$recordName'."
        }

        $recordShowArguments = @(
            'network'
            'private-dns'
            'record-set'
            'a'
            'show'
            '--resource-group'
            $PrivateDnsZoneResourceGroup
            '--zone-name'
            $PrivateDnsZoneName
            '--name'
            $recordName
        ) + $privateDnsZoneSubscriptionArguments + @(
            '--query'
            'arecords[].ipv4Address'
            '--output'
            'json'
        )

        $existingJson = & az @recordShowArguments

        $existingAddresses = @($existingJson | ConvertFrom-Json)

        foreach ($record in $group.Group) {
            if ($existingAddresses -notcontains $record.IpAddress) {
                $recordAddArguments = @(
                    'network'
                    'private-dns'
                    'record-set'
                    'a'
                    'add-record'
                    '--resource-group'
                    $PrivateDnsZoneResourceGroup
                    '--zone-name'
                    $PrivateDnsZoneName
                    '--record-set-name'
                    $recordName
                    '--ipv4-address'
                    $record.IpAddress
                ) + $privateDnsZoneSubscriptionArguments + @(
                    '--output'
                    'none'
                )

                & az @recordAddArguments

                if ($LASTEXITCODE -ne 0) {
                    throw "Failed to add $($record.IpAddress) to '$recordName'."
                }
            }
        }
    }
}

Write-Host 'Fabric private DNS synchronization completed.'
