# Prerequisites and ownership matrix

This design crosses two Microsoft Entra tenants. It succeeds only when the
Fabric workspace owner and the customer Azure network team coordinate the
change.

Complete [Step 0: Cross-tenant identity access](cross-tenant-identity.md)
before treating network connectivity as sufficient.

## Terminology

- **Tenant A - Healthcare Customer:** owns customer identities, consent,
  Conditional Access, multifactor authentication, networking, DNS, and the
  private endpoint.
- **Tenant B - Epic Provider:** owns the Fabric workspace, Warehouse
  permissions, provider service principals, and workspace Private Link
  service.
- **Workspace Private Link service:** the
  `Microsoft.Fabric/privateLinkServicesForFabric` Azure resource associated
  one-to-one with the Fabric workspace.
- **Customer private endpoint:** the customer-owned network interface that
  connects to the provider's workspace Private Link service.

## Provider prerequisites

The provider workspace team must confirm all of the following.

### Fabric requirements

- [ ] The workspace is assigned to a Fabric **F SKU** capacity.
- [ ] The provider tenant administrator enabled **Configure workspace-level
  inbound network rules**.
- [ ] The workspace ID is available.
- [ ] The Microsoft Entra tenant ID is available.
- [ ] A provider operator has Fabric workspace administrator permission.
- [ ] A provider operator can configure the workspace communication policy.
- [ ] The workspace was assessed against the current supported-item matrix.
- [ ] The workspace has no Power BI semantic models if inbound public access
  will be denied.
- [ ] The workspace isn't assigned to a deployment pipeline if inbound public
  access will be denied.
- [ ] Any SQL database in Fabric that must be used already exists before the
  workspace Private Link is enabled.

### Provider Azure requirements

- [ ] An Azure subscription and resource group exist in the provider tenant.
- [ ] The `Microsoft.Fabric` resource provider is registered or re-registered.
- [ ] The operator can deploy
  `Microsoft.Fabric/privateLinkServicesForFabric`.
- [ ] The operator can approve pending private endpoint connections.
- [ ] The provider will share the Private Link service resource ID through an
  approved secure channel.

### Provider change controls

- [ ] A maintenance window is approved.
- [ ] The provider and customer agree on a rollback owner.
- [ ] Public access won't be denied until customer tests pass.
- [ ] The provider has a tested method to set `defaultAction` back to `Allow`.
- [ ] A break-glass workspace administrator remains available.

## Customer prerequisites

### Customer Azure requirements

- [ ] An Azure subscription is available in the customer tenant.
- [ ] `Microsoft.Fabric` is registered or re-registered in the subscription.
- [ ] An existing virtual network and private endpoint subnet are available.
- [ ] The subnet has at least 10 free IP addresses per workspace endpoint.
- [ ] The operator can create private endpoints.
- [ ] The operator can join the selected subnet.
- [ ] The operator can create or update private DNS zones and virtual network
  links.
- [ ] If the zone is in a central subscription, the deployment identity can
  manage its VNet link, or central DNS owners will manage the link separately.
- [ ] The identity running DNS synchronization can create and update A records
  in the selected private DNS zone.
- [ ] The network allows required client traffic to the private endpoint.

The official Microsoft documentation includes a least-privilege custom-role
example. Prefer a scoped custom role over subscription Owner when your
organization's governance process supports it.

### Customer DNS requirements

- [ ] `privatelink.fabric.microsoft.com` can be hosted or linked in Azure
  Private DNS.
- [ ] Corporate DNS can resolve the Azure private zone.
- [ ] On-premises clients use Azure DNS Private Resolver or equivalent
  conditional forwarding when required.
- [ ] The customer can create all records listed on the approved private
  endpoint's **DNS configuration** page.
- [ ] DNS caching and Time to Live behavior are understood for rollback.

### Customer client requirements

- [ ] At least one validation client uses the target virtual network DNS path.
- [ ] PowerShell 7 or equivalent DNS/TCP tools are available.
- [ ] HTTPS on TCP 443 is permitted.
- [ ] SQL Tabular Data Stream on TCP 1433 is permitted when a Warehouse or SQL
  analytics endpoint is required.
- [ ] Proxies and traffic interception products are evaluated for bypass or
  regional egress behavior.

## Identity and authorization prerequisites

Private Link does not provide authorization.

- [ ] Epic confirmed that it is onboarded as a supported Fabric cross-tenant
  Warehouse provider.
- [ ] The customer reviewed the provider relationship and consent implications.
- [ ] The customer administrator can complete the documented Fabric
  cross-tenant consent procedure.
- [ ] Customer users or applications have identities accepted by the provider
  tenant.
- [ ] Cross-tenant access or business-to-business collaboration policies allow
  the intended users.
- [ ] Users have Fabric workspace and item permissions.
- [ ] Service principals or managed identities have only the required roles.
- [ ] Conditional Access policies are validated from the private client path.
- [ ] Multi-factor authentication and break-glass requirements are understood.

## Information the provider must supply

| Value | Why it is needed | Safe to publish? |
|---|---|---|
| Provider tenant ID | Creates the Fabric Private Link service and authenticates API calls | No |
| Fabric workspace ID | Associates the Private Link service and builds workspace FQDNs | No |
| Private Link service resource ID | Target of the customer private endpoint | No |
| Workspace-private SQL endpoint | Validates Cogito-related SQL connectivity | No |
| Supported workspace item inventory | Determines eligibility for inbound restriction | No |
| Approval contact | Approves the pending endpoint connection | No |

Exchange these values through an approved secure channel. Don't place them in
GitHub issues, pull requests, screenshots, or source files.

## Preflight decision

Do not continue if any answer below is **No**:

1. Is the workspace on F capacity?
2. Are its item types supported?
3. Can the provider create and approve the Private Link service?
4. Can the customer control the client DNS path?
5. Does the customer have identity and item authorization in the provider
   tenant?
6. Is there a tested rollback before public access is denied?
