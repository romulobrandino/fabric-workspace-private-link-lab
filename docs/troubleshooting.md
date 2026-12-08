# Troubleshooting

Troubleshoot in this order:

1. workspace eligibility;
2. private endpoint state;
3. DNS;
4. routing and proxy path;
5. workspace communication policy;
6. identity; and
7. Fabric item authorization.

## `InboundRestrictionNotEligible`

Example:

```text
This workspace contains items that do not comply with requested policy
```

Likely causes:

- Power BI semantic models;
- deployment-pipeline assignment; or
- another unsupported item or feature.

Actions:

1. inventory every workspace item;
2. compare it with the current Microsoft support matrix;
3. remove or relocate unsupported items; or
4. use a separate workspace.

## `RequestDeniedByInboundPolicy`

Example:

```text
Request is denied due to inbound communication policy
```

Check:

- client is on the approved network;
- FQDN is workspace-specific;
- DNS returns the private endpoint address;
- endpoint connection is approved;
- proxy egress doesn't bypass the endpoint; and
- correct workspace ID and `z{xy}` prefix are used.

## Connection remains pending

The provider tenant owner must approve the connection. Creating the customer
private endpoint does not automatically approve a cross-tenant request.

Confirm the resource ID targets the correct provider workspace Private Link
service and the target group is `workspace`.

## DNS resolves publicly

1. Confirm provider approval.
2. Inspect `customDnsConfigs` on the customer private endpoint.
3. Confirm required A records exist in
   `privatelink.fabric.microsoft.com`.
4. Confirm the private zone is linked to the client VNet.
5. Confirm corporate DNS forwards the zone to the correct Azure resolver.
6. Flush client and intermediary caches.
7. Check whether a proxy resolves the name from another region or network.

## DNS returns `NXDOMAIN`

Common causes:

- an empty private zone shadows public resolution;
- a record was omitted;
- the zone isn't linked to the expected VNet;
- the conditional forwarder points to the wrong resolver; or
- the workspace FQDN was constructed incorrectly.

Compare the requested name with:

```powershell
./scripts/Get-FabricWorkspaceFqdns.ps1 `
  -WorkspaceId <workspace-id>
```

## Portal shows "Access Restricted"

The portal request didn't originate from the approved workspace private
endpoint.

Validate:

- browser host DNS;
- VPN or ExpressRoute routing;
- cloud proxy behavior;
- regional egress; and
- workspace FQDN use.

## Workspace API works but SQL fails

This usually means the generic workspace path is healthy but the SQL endpoint
is incorrect or not privately resolvable.

Check:

- the provider supplied the workspace-private SQL connection string;
- the hostname contains the documented `z{xy}` segment;
- TCP 1433 is allowed;
- the SQL FQDN resolves as intended; and
- database authentication and permissions.

The Warehouse SQL FQDN isn't included in the private endpoint DNS
configuration list, so test it explicitly.

## TCP succeeds but access is denied

Network connectivity is working. Investigate:

- provider-tenant authentication;
- cross-tenant access policy;
- Conditional Access;
- Fabric workspace role;
- item permissions; and
- SQL authentication when applicable.

## Public access was denied too early

Provider rollback:

```powershell
./scripts/Set-FabricWorkspaceInboundPolicy.ps1 `
  -TenantId <provider-tenant-id> `
  -WorkspaceId <workspace-id> `
  -DefaultAction Allow
```

Wait for policy propagation before retesting. Keep the private endpoint for
diagnosis unless deletion is required by security policy.

## Private endpoint deleted but workspace can't be deleted

The provider workspace Private Link service is a separate resource. Delete it
only after all dependent private endpoints are removed and the provider has
confirmed that no other customer network uses it.

## Useful commands

```powershell
az network private-endpoint show `
  --resource-group <resource-group> `
  --name <private-endpoint-name>

az network private-dns zone show `
  --resource-group <dns-resource-group> `
  --name privatelink.fabric.microsoft.com

az network private-dns record-set a list `
  --resource-group <dns-resource-group> `
  --zone-name privatelink.fabric.microsoft.com `
  --output table
```

Use [Microsoft Fabric support](https://support.fabric.microsoft.com/) when
service-side validation is required.
