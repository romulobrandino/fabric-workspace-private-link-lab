targetScope = 'resourceGroup'

@description('Azure region for the customer private endpoint.')
param location string = resourceGroup().location

@description('Subscription ID containing the existing customer virtual network.')
param vnetSubscriptionId string = subscription().subscriptionId

@description('Resource group containing the existing customer virtual network.')
param vnetResourceGroupName string

@description('Name of the existing customer virtual network.')
param vnetName string

@description('Name of the existing private endpoint subnet.')
param subnetName string

@description('Cross-tenant resource ID supplied by the Fabric workspace Private Link service owner.')
param privateLinkServiceResourceId string

@description('Name of the customer private endpoint.')
param privateEndpointName string = 'pe-fabric-workspace'

@description('Name of the private endpoint network interface.')
param privateEndpointNicName string = 'nic-${privateEndpointName}'

@description('Name of the manual Private Link connection.')
param privateConnectionName string = 'fabric-workspace'

@description('Message shown to the provider when approving the connection.')
@maxLength(140)
param requestMessage string = 'Customer private connection request for the approved Fabric workspace.'

@description('Private DNS zone used by Microsoft Fabric workspace private links.')
param privateDnsZoneName string = 'privatelink.fabric.microsoft.com'

@description('Create a new Private DNS zone. Set false to use an existing central zone.')
param createPrivateDnsZone bool = true

@description('Subscription ID containing or receiving the Private DNS zone.')
param privateDnsZoneSubscriptionId string = subscription().subscriptionId

@description('Resource group containing or receiving the Private DNS zone.')
param privateDnsZoneResourceGroupName string = resourceGroup().name

@description('Name of the private DNS virtual network link.')
param privateDnsVnetLinkName string = 'link-${vnetName}'

@description('Create or manage the virtual network link. Set false when a central DNS team already manages the link.')
param managePrivateDnsVnetLink bool = true

@description('Enable public DNS recursion when the private zone returns NXDOMAIN for another Fabric workspace.')
param enableInternetFallback bool = true

resource vnet 'Microsoft.Network/virtualNetworks@2024-07-01' existing = {
  name: vnetName
  scope: resourceGroup(vnetSubscriptionId, vnetResourceGroupName)
}

resource subnet 'Microsoft.Network/virtualNetworks/subnets@2024-07-01' existing = {
  name: subnetName
  parent: vnet
}

var dnsResolutionPolicy = enableInternetFallback ? 'NxDomainRedirect' : 'Default'
var privateDnsZoneId = resourceId(
  privateDnsZoneSubscriptionId,
  privateDnsZoneResourceGroupName,
  'Microsoft.Network/privateDnsZones',
  privateDnsZoneName
)

module newPrivateDns './modules/private-dns-new.bicep' = if (createPrivateDnsZone) {
  name: 'new-fabric-private-dns-${uniqueString(privateDnsZoneId, vnet.id)}'
  scope: resourceGroup(privateDnsZoneSubscriptionId, privateDnsZoneResourceGroupName)
  params: {
    manageVnetLink: managePrivateDnsVnetLink
    privateDnsVnetLinkName: privateDnsVnetLinkName
    privateDnsZoneName: privateDnsZoneName
    resolutionPolicy: dnsResolutionPolicy
    vnetId: vnet.id
  }
}

module existingPrivateDns './modules/private-dns-existing.bicep' = if (!createPrivateDnsZone && managePrivateDnsVnetLink) {
  name: 'existing-fabric-private-dns-${uniqueString(privateDnsZoneId, vnet.id)}'
  scope: resourceGroup(privateDnsZoneSubscriptionId, privateDnsZoneResourceGroupName)
  params: {
    manageVnetLink: managePrivateDnsVnetLink
    privateDnsVnetLinkName: privateDnsVnetLinkName
    privateDnsZoneName: privateDnsZoneName
    resolutionPolicy: dnsResolutionPolicy
    vnetId: vnet.id
  }
}

resource privateEndpoint 'Microsoft.Network/privateEndpoints@2024-07-01' = {
  name: privateEndpointName
  location: location
  properties: {
    customNetworkInterfaceName: privateEndpointNicName
    subnet: {
      id: subnet.id
    }
    manualPrivateLinkServiceConnections: [
      {
        name: privateConnectionName
        properties: {
          groupIds: [
            'workspace'
          ]
          privateLinkServiceId: privateLinkServiceResourceId
          requestMessage: requestMessage
        }
      }
    ]
  }
}

output privateEndpointId string = privateEndpoint.id
output privateEndpointName string = privateEndpoint.name
output privateDnsZoneId string = privateDnsZoneId
output privateDnsZoneName string = privateDnsZoneName
output privateDnsVnetLinkManaged bool = managePrivateDnsVnetLink
output dnsResolutionPolicy string = managePrivateDnsVnetLink ? dnsResolutionPolicy : 'NotManaged'
output approvalRequired bool = true
output nextStep string = 'The provider workspace Private Link service owner must approve the pending connection before DNS records are synchronized.'
