targetScope = 'resourceGroup'

@description('Name of the existing central Fabric workspace Private DNS zone.')
param privateDnsZoneName string

@description('Name of the virtual network link.')
param privateDnsVnetLinkName string

@description('Full resource ID of the customer virtual network.')
param vnetId string

@description('Create or update the virtual network link.')
param manageVnetLink bool

@allowed([
  'Default'
  'NxDomainRedirect'
])
@description('DNS resolution policy for the virtual network link.')
param resolutionPolicy string

resource privateDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' existing = {
  name: privateDnsZoneName
}

resource privateDnsVnetLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2024-06-01' = if (manageVnetLink) {
  name: privateDnsVnetLinkName
  location: 'global'
  parent: privateDnsZone
  properties: {
    registrationEnabled: false
    resolutionPolicy: resolutionPolicy
    virtualNetwork: {
      id: vnetId
    }
  }
}

output privateDnsZoneId string = privateDnsZone.id
output vnetLinkManaged bool = manageVnetLink
