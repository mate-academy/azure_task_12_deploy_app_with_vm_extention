$ErrorActionPreference = "Stop"

$location = "denmarkeast" # any region that is available in your Azure subscription
$resourceGroupName = "mate-azure-task-12"
$networkSecurityGroupName = "defaultnsg"
$virtualNetworkName = "vnet"
$subnetName = "default"
$vnetAddressPrefix = "10.0.0.0/16"
$subnetAddressPrefix = "10.0.0.0/24"
$sshKeyName = "linuxboxsshkey"
$sshKeyPublicKey = (Get-Content "$HOME/.ssh/id_rsa.pub" -Raw).Trim()
$publicIpAddressName = "linuxboxpip"
$vmName = "matebox"
$vmImage = "Ubuntu2204"
$vmSize = "Standard_B1s"
$vmCount = 1
$dnsLabel = "matetask" + (Get-Random -Count 1) 

Write-Host "Creating a resource group $resourceGroupName ..."
New-AzResourceGroup -Name $resourceGroupName -Location $location

Write-Host "Creating a network security group $networkSecurityGroupName ..."
$nsgRuleSSH = New-AzNetworkSecurityRuleConfig -Name SSH  -Protocol Tcp -Direction Inbound -Priority 1001 -SourceAddressPrefix * -SourcePortRange * -DestinationAddressPrefix * -DestinationPortRange 22 -Access Allow;
$nsgRuleHTTP = New-AzNetworkSecurityRuleConfig -Name HTTP  -Protocol Tcp -Direction Inbound -Priority 1002 -SourceAddressPrefix * -SourcePortRange * -DestinationAddressPrefix * -DestinationPortRange 8080 -Access Allow;
New-AzNetworkSecurityGroup -Name $networkSecurityGroupName -ResourceGroupName $resourceGroupName -Location $location -SecurityRules $nsgRuleSSH, $nsgRuleHTTP

$subnet = New-AzVirtualNetworkSubnetConfig -Name $subnetName -AddressPrefix $subnetAddressPrefix
New-AzVirtualNetwork -Name $virtualNetworkName -ResourceGroupName $resourceGroupName -Location $location -AddressPrefix $vnetAddressPrefix -Subnet $subnet

New-AzSshKey -Name $sshKeyName -ResourceGroupName $resourceGroupName -PublicKey $sshKeyPublicKey -Location $location

$credential = Get-Credential -UserName "anna" -Message "Enter VM credentials"

$settings = @{
    fileUris = @(
        "https://raw.githubusercontent.com/annababoi/azure_task_12_deploy_app_with_vm_extention/main/install-app.sh"
    )
    commandToExecute = "bash install-app.sh"
} | ConvertTo-Json -Compress

for ($i = 1; $i -le $vmCount; $i++) {

    $currentVmName = "$vmName-$i"
    $currentPublicIpName = "$publicIpAddressName-$i"
    $currentDnsLabel = "$dnsLabel-$i"

    Write-Host "Creating VM $currentVmName ..."

    New-AzPublicIpAddress `
        -Name $currentPublicIpName `
        -ResourceGroupName $resourceGroupName `
        -Location $location `
        -Sku Standard `
        -AllocationMethod Static `
        -DomainNameLabel $currentDnsLabel

    New-AzVm `
        -ResourceGroupName $resourceGroupName `
        -Name $currentVmName `
        -Location $location `
        -Image $vmImage `
        -Size $vmSize `
        -SubnetName $subnetName `
        -VirtualNetworkName $virtualNetworkName `
        -SecurityGroupName $networkSecurityGroupName `
        -SshKeyName $sshKeyName `
        -Credential $credential `
        -PublicIpAddressName $currentPublicIpName

    Set-AzVMExtension `
        -ResourceGroupName $resourceGroupName `
        -VMName $currentVmName `
        -Location $location `
        -Name "CustomScript" `
        -Publisher "Microsoft.Azure.Extensions" `
        -ExtensionType "CustomScript" `
        -TypeHandlerVersion "2.1" `
        -SettingString $settings

    $publicIp = Get-AzPublicIpAddress `
        -ResourceGroupName $resourceGroupName `
        -Name $currentPublicIpName

    Write-Host "Todo App URL: http://$($publicIp.DnsSettings.Fqdn):8080"
}