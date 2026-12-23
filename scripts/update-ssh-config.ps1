[CmdletBinding()]
param(
    [string]$TerraformDirectory = (Join-Path $PSScriptRoot '..\terraform')
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$terraformPath = (Resolve-Path $TerraformDirectory).Path
$privateKey = Join-Path $env:USERPROFILE '.ssh\k8s-homelab'
$publicKey = "$privateKey.pub"

if (-not (Test-Path -LiteralPath $privateKey) -or -not (Test-Path -LiteralPath $publicKey)) {
    throw "The canonical SSH key pair was not found at '$privateKey' and '$publicKey'."
}

$terraformJson = (& terraform "-chdir=$terraformPath" output -json | Out-String).Trim()
if (-not $terraformJson) {
    throw "Terraform returned no outputs. Run 'terraform apply' first."
}

$outputs = $terraformJson | ConvertFrom-Json
$controlPlaneIp = $outputs.control_plane_public_ip.value
$workerIps = @($outputs.worker_public_ips.value)
if ([string]::IsNullOrWhiteSpace($controlPlaneIp) -or $workerIps.Count -lt 2) {
    throw 'Terraform outputs do not contain a control-plane IP and at least two worker IPs.'
}

$nodes = @(
    @{ Alias = 'k8s-cp'; Ip = $controlPlaneIp }
)
for ($i = 0; $i -lt $workerIps.Count; $i++) {
    $nodes += @{ Alias = "k8s-w$($i + 1)"; Ip = $workerIps[$i] }
}

$windowsSshDir = Join-Path $env:USERPROFILE '.ssh'
$gitBashHome = Split-Path $repoRoot -Parent
$gitBashSshDir = Join-Path $gitBashHome '.ssh'
$windowsConfig = Join-Path $windowsSshDir 'config'
$gitBashConfig = Join-Path $gitBashSshDir 'config'
$windowsIdentity = $privateKey.Replace('\', '/')
$gitBashIdentity = '/' + $privateKey.Substring(0, 1).ToLower() + $privateKey.Substring(2).Replace('\', '/')
$begin = '# BEGIN k8s-homelab managed hosts'
$end = '# END k8s-homelab managed hosts'

function Update-SshConfig {
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$IdentityFile
    )

    $directory = Split-Path $Path -Parent
    New-Item -ItemType Directory -Force -Path $directory | Out-Null
    $existing = if (Test-Path -LiteralPath $Path) { Get-Content -Raw -LiteralPath $Path } else { '' }
    $managedPattern = '(?s)\r?\n?# BEGIN k8s-homelab managed hosts.*?# END k8s-homelab managed hosts\r?\n?'
    $base = [regex]::Replace($existing, $managedPattern, '').TrimEnd()

    $lines = @('', $begin)
    foreach ($node in $nodes) {
        $lines += @(
            "Host $($node.Alias)",
            "    HostName $($node.Ip)",
            '    User azureuser',
            "    IdentityFile $IdentityFile",
            '    IdentitiesOnly yes',
            ''
        )
    }
    $lines += $end
    $content = (($base + ($lines -join "`r`n")) + "`r`n")
    Set-Content -LiteralPath $Path -Value $content -Encoding utf8
}

Update-SshConfig -Path $windowsConfig -IdentityFile $windowsIdentity
Update-SshConfig -Path $gitBashConfig -IdentityFile $gitBashIdentity

Write-Host 'SSH aliases updated:' -ForegroundColor Green
foreach ($node in $nodes) {
    Write-Host ("  {0} -> {1}" -f $node.Alias, $node.Ip)
}
Write-Host "`nUse these commands from PowerShell or Git Bash:"
Write-Host '  ssh k8s-cp'
Write-Host '  ssh k8s-w1'
Write-Host '  ssh k8s-w2'
Write-Host '  scp .\file.txt k8s-cp:~/file.txt'
Write-Host "`nConfigs written to:"
Write-Host "  $windowsConfig"
Write-Host "  $gitBashConfig"
