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

@description('Name of the private DNS virtual network link.')
param privateDnsVnetLinkName string = 'link-${vnetName}'

resource vnet 'Microsoft.Network/virtualNetworks@2024-07-01' existing = {
  name: vnetName
  scope: resourceGroup(vnetSubscriptionId, vnetResourceGroupName)
}

resource subnet 'Microsoft.Network/virtualNetworks/subnets@2024-07-01' existing = {
  name: subnetName
  parent: vnet
}

resource privateDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: privateDnsZoneName
  location: 'global'
}

resource privateDnsVnetLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  name: privateDnsVnetLinkName
  location: 'global'
  parent: privateDnsZone
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: vnet.id
    }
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
output privateDnsZoneId string = privateDnsZone.id
output privateDnsZoneName string = privateDnsZone.name
output approvalRequired bool = true
output nextStep string = 'The provider workspace Private Link service owner must approve the pending connection before DNS records are synchronized.'
