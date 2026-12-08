[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param(
    [Parameter(Mandatory)]
    [guid]$TenantId,

    [Parameter(Mandatory)]
    [guid]$WorkspaceId,

    [Parameter(Mandatory)]
    [ValidateSet('Allow', 'Deny')]
    [string]$DefaultAction
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Command az -ErrorAction SilentlyContinue)) {
    throw 'Azure CLI was not found. Install Azure CLI and authenticate to the provider tenant.'
}

$token = az account get-access-token `
    --tenant $TenantId.ToString('D') `
    --resource 'https://api.fabric.microsoft.com' `
    --query accessToken `
    --output tsv

if ($LASTEXITCODE -ne 0 -or -not $token) {
    throw 'Unable to acquire a Microsoft Fabric API token. Authenticate to the provider tenant and retry.'
}

$uri = "https://api.fabric.microsoft.com/v1/workspaces/$($WorkspaceId.ToString('D'))/networking/communicationPolicy"
$headers = @{
    Authorization = "Bearer $token"
    'Content-Type' = 'application/json'
}

try {
    $currentPolicy = Invoke-RestMethod `
        -Method Get `
        -Uri $uri `
        -Headers $headers

    Write-Host 'Current workspace communication policy:'
    $currentPolicy | ConvertTo-Json -Depth 10
}
catch {
    Write-Warning "Unable to read the current communication policy: $($_.Exception.Message)"
    Write-Warning 'Review the Microsoft access matrix for communication policy API availability before continuing.'
}

$body = @{
    inbound = @{
        publicAccessRules = @{
            defaultAction = $DefaultAction
        }
    }
} | ConvertTo-Json -Depth 10

if ($PSCmdlet.ShouldProcess(
    $WorkspaceId,
    "Set Fabric workspace public access default action to $DefaultAction"
)) {
    try {
        Invoke-RestMethod `
            -Method Put `
            -Uri $uri `
            -Headers $headers `
            -Body $body | Out-Null
    }
    catch {
        throw "Failed to update the workspace communication policy: $($_.Exception.Message)"
    }

    $updatedPolicy = Invoke-RestMethod `
        -Method Get `
        -Uri $uri `
        -Headers $headers

    Write-Host 'Updated workspace communication policy:'
    $updatedPolicy | ConvertTo-Json -Depth 10
    Write-Host 'Microsoft documents that policy changes can take up to 30 minutes to take effect.'
}
