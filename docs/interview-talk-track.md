# Interview talk track

## Twenty-second Cogito definition

> Epic Cogito is Epic's analytics and business intelligence environment. It
> combines tools such as Radar, Reporting Workbench, SlicerDicer, and the
> Analytics Catalog with operational and analytical data stores including
> Chronicles, Clarity, and Caboodle. Health systems use it to turn clinical,
> operational, and financial data into governed dashboards, reports, cohorts,
> and decisions.

## Thirty-second summary

> The use case is private cross-tenant access from a healthcare customer's
> Azure network to an Epic-managed Microsoft Fabric workspace used for Cogito
> analytics. Step zero is identity: the customer consents to Fabric
> cross-tenant Warehouse access, and Epic grants the approved customer
> principals permission in the provider tenant. The provider then creates a
> workspace-specific Fabric Private Link
> service. The customer creates a private endpoint and private DNS records in
> its own tenant. Epic approves the connection, the customer validates the
> workspace and SQL endpoint privately, and only then does the workspace owner
> deny public inbound access. Network isolation and Fabric authorization remain
> separate controls.

## Two-minute architecture explanation

> I split the design into provider, customer, DNS, and identity boundaries.
>
> In the provider tenant, the Cogito-related Fabric workspace must run on an F
> capacity and contain only supported items. The workspace owner creates a
> `Microsoft.Fabric/privateLinkServicesForFabric` resource tied to the provider
> tenant ID and workspace ID.
>
> In the customer tenant, I recommend a private endpoint in an existing
> governed virtual network and guide the network team through its deployment.
> Because the connection is cross-tenant, the design uses the provider's
> Private Link service resource ID and a manual connection targeting the
> `workspace` subresource. The provider approves that request.
>
> After approval, the customer creates the records reported by the endpoint in
> `privatelink.fabric.microsoft.com` and integrates the zone with its corporate
> DNS path. I validate the workspace-specific FQDNs on TCP 443 and the
> provider-supplied private SQL endpoint on TCP 1433.
>
> Only after DNS, network, identity, and item-access tests pass do I ask the
> workspace owner to set public access to Deny. I keep an explicit rollback to
> Allow because policy propagation can take time and an incorrect DNS path can
> lock users out.

## What makes the design secure

- Workspace scope instead of tenant-wide disruption.
- Private endpoint IPs in the customer network.
- Provider approval of every cross-tenant connection.
- Private DNS controlled by the customer.
- Public access denied only after validation.
- Microsoft Entra authentication and Fabric authorization remain mandatory.
- No credentials or customer identifiers in code.
- Separate design for Fabric outbound connections.

## Questions I would ask before designing

1. Who owns the Fabric workspace and capacity?
2. Is the workspace in the customer tenant or the Epic/provider tenant?
3. Which Fabric item types are present?
4. Are there Power BI semantic models or deployment pipelines?
5. Which client networks require access?
6. Is the customer using ExpressRoute, VPN, Azure DNS Private Resolver, or
   another DNS platform?
7. What is the provider-supplied SQL endpoint?
8. Which identities and applications need workspace or item permissions?
9. Are proxies or traffic interceptors in the path?
10. What is the tested rollback if public access restriction blocks users?

## Important distinction

> Private Link solves inbound network transport. It does not grant data access,
> replace Microsoft Entra authorization, or secure Fabric's outbound
> connections to external data sources.

## Honest limitation statement

> Before proposing this for a Cogito workspace, I would ask Epic to confirm the
> item inventory and supportability. Workspace-level private links don't
> support Power BI semantic models or deployment pipelines in restricted
> workspaces, and SQL endpoints require their private-link-specific connection
> strings. I would not promise the design until those prerequisites are
> validated.

## Whiteboard sequence

Draw in this order:

1. customer users and applications;
2. customer corporate network;
3. ExpressRoute or VPN;
4. customer Azure VNet and private endpoint;
5. customer private DNS;
6. cross-tenant Private Link connection;
7. provider Fabric workspace;
8. OneLake and SQL endpoint;
9. separate identity/authorization arrow; and
10. public-access deny control plus rollback.

## Closing

> My role as an infrastructure Solution Engineer is to make the data platform
> privately reachable, supportable, and reversible. I guide the customer's
> network team on the private endpoint, DNS, and validation plan, and I
> coordinate with the workspace owner on eligibility and approval.
