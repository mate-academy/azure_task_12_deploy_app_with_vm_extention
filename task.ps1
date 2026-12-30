param(
    [string]$sshKeyPath = "$HOME/.ssh/id_ed25519.pub"
)
$ErrorActionPreference = "Stop"
$location = "denmarkeast" # any region that is available in your Azure subscription
$resourceGroupName = "mate-azure-task-12"
$networkSecurityGroupName = "defaultnsg"
$virtualNetworkName = "vnet"
$subnetName = "default"
$vnetAddressPrefix = "10.0.0.0/16"
$subnetAddressPrefix = "10.0.0.0/24"
$sshKeyName = "linuxboxsshkey"
#$sshKeyPublicKey = Get-Content "~/.ssh/id_rsa.pub"
#$publicIpAddressName = "linuxboxpip"
#$vmName = "matebox"
$vmImage = "Ubuntu2204"
$vmSize = "Standard_B1s"
$vmCount = 1
#$dnsLabel = "matetask" + (Get-Random -Count 1)

Write-Host "Creating a resource group $resourceGroupName ..."
New-AzResourceGroup -Name $resourceGroupName -Location $location

Write-Host "Creating a network security group $networkSecurityGroupName ..."
$nsgRuleSSH = New-AzNetworkSecurityRuleConfig -Name SSH  -Protocol Tcp -Direction Inbound -Priority 1001 -SourceAddressPrefix * -SourcePortRange * -DestinationAddressPrefix * -DestinationPortRange 22 -Access Allow;
$nsgRuleHTTP = New-AzNetworkSecurityRuleConfig -Name HTTP  -Protocol Tcp -Direction Inbound -Priority 1002 -SourceAddressPrefix * -SourcePortRange * -DestinationAddressPrefix * -DestinationPortRange 8080 -Access Allow;
New-AzNetworkSecurityGroup -Name $networkSecurityGroupName -ResourceGroupName $resourceGroupName -Location $location -SecurityRules $nsgRuleSSH, $nsgRuleHTTP

$subnet = New-AzVirtualNetworkSubnetConfig -Name $subnetName -AddressPrefix $subnetAddressPrefix
New-AzVirtualNetwork -Name $virtualNetworkName -ResourceGroupName $resourceGroupName -Location $location -AddressPrefix $vnetAddressPrefix -Subnet $subnet

if (Test-Path -LiteralPath $sshKeyPath -PathType Leaf) {
    $sshKeyPublicKey = (Get-Content -LiteralPath $sshKeyPath -Raw).Trim()

    New-AzSshKey `
        -Name $sshKeyName `
        -ResourceGroupName $resourceGroupName `
        -Location $location `
        -PublicKey $sshKeyPublicKey
}
else {
    New-AzSshKey `
        -Name $sshKeyName `
        -ResourceGroupName $resourceGroupName `
        -Location $location
}
for ($i = 1; $i -le $vmCount; $i++) {
    $vmName = "matebox-$i"
    $publicIpAddressName = "linuxboxpip-$i"
    $dnsLabel = "matetask" + (Get-Random)
New-AzPublicIpAddress -Name $publicIpAddressName -ResourceGroupName $resourceGroupName -Location $location -Sku Standard -AllocationMethod Static -DomainNameLabel $dnsLabel
$credential = [PSCredential]::new(
    "azureuser",
    [System.Security.SecureString]::new()
)
New-AzVm `
-ResourceGroupName $resourceGroupName `
-Name $vmName `
-Location $location `
-image $vmImage `
-size $vmSize `
-SubnetName $subnetName `
-VirtualNetworkName $virtualNetworkName `
-SecurityGroupName $networkSecurityGroupName `
-SshKeyName $sshKeyName `
-PublicIpAddressName $publicIpAddressName `
-Credential $credential `
-SecurityType Standard

# ↓↓↓ Write your code here ↓↓↓
$settings = @{
    fileUris = @(
        "https://raw.githubusercontent.com/tapochol/azure_task_12_deploy_app_with_vm_extention/main/install-app.sh"
    )
    commandToExecute = "bash install-app.sh"
}

Set-AzVMExtension `
    -ResourceGroupName $resourceGroupName `
    -VMName $vmName `
    -Location $location `
    -Name "CustomScript" `
    -Publisher "Microsoft.Azure.Extensions" `
    -ExtensionType "CustomScript" `
    -TypeHandlerVersion "2.1" `
    -Settings $settings
}