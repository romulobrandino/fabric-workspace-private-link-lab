targetScope = 'resourceGroup'

@description('Azure region for the isolated lab virtual network.')
param location string = resourceGroup().location

@description('Name of the lab virtual network.')
param vnetName string = 'vnet-fabric-private-lab'

@description('Name of the private endpoint subnet.')
param subnetName string = 'snet-private-endpoints'

@description('Address prefix for the virtual network.')
param vnetAddressPrefix string = '10.42.0.0/16'

@description('Address prefix for the private endpoint subnet.')
param subnetAddressPrefix string = '10.42.1.0/24'

resource vnet 'Microsoft.Network/virtualNetworks@2024-07-01' = {
  name: vnetName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        vnetAddressPrefix
      ]
    }
    subnets: [
      {
        name: subnetName
        properties: {
          addressPrefix: subnetAddressPrefix
          privateEndpointNetworkPolicies: 'Disabled'
        }
      }
    ]
  }
}

output vnetId string = vnet.id
output vnetName string = vnet.name
output subnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', vnet.name, subnetName)
output subnetName string = subnetName
