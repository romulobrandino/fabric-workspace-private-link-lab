# Step-by-step deployment

This runbook separates provider and customer responsibilities. Replace every
placeholder locally; never commit real identifiers.

## Phase 0: preflight

Complete [Prerequisites](prerequisites.md) and review
[Limitations](limitations.md).

Capture a change record containing:

- provider and customer owners;
- maintenance window;
- workspace compatibility result;
- provider tenant and workspace IDs;
- provider Private Link service resource ID;
- customer resource group, virtual network, and subnet;
- expected workspace and SQL endpoint FQDNs;
- approval and rollback contacts; and
- success and rollback criteria.

## Phase 1: provider tenant preparation

### 1. Enable workspace inbound rules

A Fabric administrator enables:

```text
Admin portal
  -> Tenant settings
  -> Advanced networking
  -> Configure workspace-level inbound network rules
```

Microsoft documents that tenant-setting changes can take up to 15 minutes.

### 2. Verify workspace compatibility

Confirm:

- F SKU capacity;
- no unsupported item types;
- no Power BI semantic models;
- no deployment-pipeline assignment; and
- required Cogito-related item types are listed as supported.

Do not use a production workspace as the first test if its eligibility is
uncertain.

### 3. Register the Fabric provider

Run in the provider Azure subscription:

```powershell
az provider register `
  --namespace Microsoft.Fabric `
  --wait
```

Microsoft recommends re-registering `Microsoft.Fabric` when workspace-level
private links are configured for the first time in a tenant.

### 4. Create the workspace Private Link service

```powershell
az deployment group create `
  --resource-group <provider-resource-group> `
  --template-file infra/provider/fabric-private-link-service.json `
  --parameters `
      fabricPrivateLinkServiceName=<resource-name> `
      tenantId=<provider-tenant-id> `
      workspaceId=<workspace-id>
```

Capture the deployment output:

```powershell
$providerPlsId = az deployment group show `
  --resource-group <provider-resource-group> `
  --name <deployment-name> `
  --query properties.outputs.privateLinkServiceResourceId.value `
  --output tsv
```

Share the resource ID with the customer through an approved secure channel.

## Phase 2: customer tenant preparation

### 5. Register the Fabric provider

```powershell
az provider register `
  --namespace Microsoft.Fabric `
  --wait
```

### 6. Prepare the virtual network

Use an existing governed virtual network whenever possible. The selected
subnet should:

- have at least 10 free IP addresses per workspace private endpoint;
- be reachable from intended customer clients;
- use a DNS path that can resolve the private zone; and
- comply with customer network policies.

For an isolated demonstration network:

```powershell
az deployment group create `
  --resource-group <customer-network-resource-group> `
  --template-file infra/customer/lab-vnet.bicep `
  --parameters `
      vnetName=vnet-fabric-private-lab `
      subnetName=snet-private-endpoints
```

The lab template does not deploy a virtual machine or Bastion.

### 7. Create the customer private endpoint

Copy and edit the example parameters:

```powershell
Copy-Item `
  infra/customer/main.bicepparam.example `
  infra/customer/main.bicepparam
```

Deploy:

```powershell
az deployment group create `
  --resource-group <customer-private-endpoint-resource-group> `
  --template-file infra/customer/main.bicep `
  --parameters infra/customer/main.bicepparam
```

The Bicep template creates:

- a manual private endpoint connection to the provider resource ID;
- `privatelink.fabric.microsoft.com`; and
- a virtual network link to the customer VNet.

It does not create DNS A records because Microsoft requires the customer to use
the records reported by the approved private endpoint.

## Phase 3: provider approval

### 8. Approve the pending connection

The provider Private Link service owner:

1. opens the Fabric workspace Private Link service in Azure;
2. reviews the requesting subscription and private endpoint;
3. confirms the request with the customer change owner; and
4. approves the connection.

Record the approval time and approver in the change record.

## Phase 4: customer DNS

### 9. Inspect private endpoint DNS configuration

Wait until the connection state is `Approved`, then inspect:

```powershell
az network private-endpoint show `
  --resource-group <customer-private-endpoint-resource-group> `
  --name <private-endpoint-name> `
  --query customDnsConfigs
```

### 10. Create the reported records

```powershell
./scripts/Sync-FabricPrivateDnsRecords.ps1 `
  -PrivateEndpointResourceGroup <customer-private-endpoint-resource-group> `
  -PrivateEndpointName <private-endpoint-name> `
  -PrivateDnsZoneResourceGroup <customer-private-endpoint-resource-group>
```

Review the proposed changes before using `-Apply`.

For corporate clients, configure conditional forwarding to the Azure private
zone through the customer's approved resolver architecture.

### 11. Validate name resolution

```powershell
./scripts/Get-FabricWorkspaceFqdns.ps1 `
  -WorkspaceId <workspace-id>
```

From the customer network:

```powershell
Resolve-DnsName `
  <workspace-id-without-dashes>.z<first-two-characters>.w.api.fabric.microsoft.com
```

The address must match the private endpoint configuration. Test every required
workspace endpoint, not only the API endpoint.

## Phase 5: application and SQL validation

### 12. Validate network connectivity

```powershell
./scripts/Test-FabricPrivateConnectivity.ps1 `
  -WorkspaceId <workspace-id> `
  -SqlEndpoint <provider-supplied-private-link-sql-endpoint>
```

Validate:

- private IP resolution;
- TCP 443 for workspace endpoints;
- TCP 1433 for the provider-supplied SQL endpoint when required;
- Fabric portal access from the private client path;
- authentication in the provider tenant; and
- authorization to the required Fabric items.

### 13. Perform a negative test

From a client outside the approved network:

- before public access is denied, document the expected public behavior;
- after public access is denied, verify the workspace returns an access
  restriction and doesn't expose data.

## Phase 6: deny public workspace access

### 14. Confirm the go/no-go checklist

- [ ] Private endpoint approved.
- [ ] All required DNS records resolve privately.
- [ ] Workspace API reachable on TCP 443.
- [ ] Required SQL endpoint reachable on TCP 1433.
- [ ] Authorized user can access required items.
- [ ] Unapproved client test is ready.
- [ ] Provider rollback operator is present.

### 15. Set the communication policy

Provider portal method:

```text
Workspace settings
  -> Inbound networking
  -> Allow connections from selected networks and workspace level private links
```

Provider API method:

```powershell
./scripts/Set-FabricWorkspaceInboundPolicy.ps1 `
  -TenantId <provider-tenant-id> `
  -WorkspaceId <workspace-id> `
  -DefaultAction Deny
```

Microsoft states that the workspace setting can take up to 30 minutes to take
effect.

### 16. Repeat validation

Repeat all private and negative tests after policy propagation.

## Rollback

If authorized clients can't reach the workspace:

1. Set the workspace communication policy to `Allow`.
2. Wait for policy propagation.
3. Confirm public access from the approved administrative path.
4. Keep the private endpoint for troubleshooting unless security policy
   requires immediate removal.
5. Validate provider approval state, customer DNS, routing, proxy behavior, and
   identity separately.

Rollback command:

```powershell
./scripts/Set-FabricWorkspaceInboundPolicy.ps1 `
  -TenantId <provider-tenant-id> `
  -WorkspaceId <workspace-id> `
  -DefaultAction Allow
```

Don't delete the provider Private Link service while customer endpoints still
depend on it. A workspace can't be deleted while its Private Link service
exists.
