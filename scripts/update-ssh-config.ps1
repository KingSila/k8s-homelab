[CmdletBinding()]
param(
    [string]$TerraformDirectory = (Join-Path $PSScriptRoot '..\terraform'),
    # Git Bash sets HOME independently from the Windows user profile. Pass this
    # only when invoking the script from a Git Bash installation with a custom HOME.
    [string]$GitBashHome
)

$ErrorActionPreference = 'Stop'

function Convert-GitBashPathToWindows {
    param([Parameter(Mandatory)] [string]$Path)

    if ($Path -match '^/([A-Za-z])(?:/(.*))?$') {
        $drive = $Matches[1].ToUpperInvariant()
        $rest = if ($Matches[2]) { $Matches[2] -replace '/', '\' } else { '' }
        return "${drive}:\$rest"
    }

    return $Path
}

function Convert-WindowsPathToGitBash {
    param([Parameter(Mandatory)] [string]$Path)

    $fullPath = [System.IO.Path]::GetFullPath($Path)
    if ($fullPath -match '^([A-Za-z]):\\(.*)$') {
        return '/' + $Matches[1].ToLowerInvariant() + '/' + ($Matches[2] -replace '\\', '/')
    }

    throw "Cannot convert Windows path '$Path' to a Git Bash path."
}

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$terraformInput = Convert-GitBashPathToWindows $TerraformDirectory
$terraformPath = (Resolve-Path -LiteralPath $terraformInput).Path

# Resolve the real Windows profile rather than relying on HOME. In Git Bash,
# HOME can point at the repository tree instead of C:\Users\<user>.
$userProfile = [Environment]::GetFolderPath('UserProfile')
if ([string]::IsNullOrWhiteSpace($userProfile)) {
    $userProfile = $env:USERPROFILE
}
if ([string]::IsNullOrWhiteSpace($userProfile)) {
    throw 'Unable to determine the Windows user profile directory.'
}

$privateKey = Join-Path $userProfile '.ssh\k8s-homelab'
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

$windowsSshDir = Join-Path $userProfile '.ssh'
$windowsConfig = Join-Path $windowsSshDir 'config'

if ([string]::IsNullOrWhiteSpace($GitBashHome)) {
    # HOME is also commonly defined in PowerShell, so only consume it when
    # the parent environment identifies Git Bash. Otherwise retain the
    # repository-local Git Bash home used by this repo.
    $runningFromGitBash =
        ($env:MSYSTEM -match '^(MINGW|MSYS)') -or
        ($env:SHELL -match '(bash|sh)(\.exe)?$')

    if ($runningFromGitBash -and -not [string]::IsNullOrWhiteSpace($env:HOME)) {
        $GitBashHome = Convert-GitBashPathToWindows $env:HOME
    } else {
        $GitBashHome = Split-Path $repoRoot -Parent
    }
} else {
    $GitBashHome = Convert-GitBashPathToWindows $GitBashHome
}

$gitBashSshDir = Join-Path $GitBashHome '.ssh'
$gitBashConfig = Join-Path $gitBashSshDir 'config'
$windowsIdentity = [System.IO.Path]::GetFullPath($privateKey).Replace('\', '/')
$gitBashIdentity = Convert-WindowsPathToGitBash $privateKey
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

    # Windows PowerShell's Set-Content -Encoding utf8 writes a BOM. OpenSSH
    # in Git Bash can interpret that BOM as part of the first configuration
    # keyword, so write UTF-8 without a BOM explicitly.
    [System.IO.File]::WriteAllText(
        $Path,
        $content,
        [System.Text.UTF8Encoding]::new($false)
    )
}

Update-SshConfig -Path $windowsConfig -IdentityFile $windowsIdentity
if ([System.IO.Path]::GetFullPath($gitBashConfig) -ne [System.IO.Path]::GetFullPath($windowsConfig)) {
    Update-SshConfig -Path $gitBashConfig -IdentityFile $gitBashIdentity
}

Write-Host 'SSH aliases updated:' -ForegroundColor Green
foreach ($node in $nodes) {
    Write-Host ("  {0} -> {1}" -f $node.Alias, $node.Ip)
}
Write-Host "`nUse these commands from PowerShell or Git Bash:"
Write-Host '  ssh k8s-cp'
Write-Host '  ssh k8s-w1'
Write-Host '  ssh k8s-w2'
Write-Host "  scp ./file.txt k8s-cp:~/file.txt"
Write-Host "`nConfigs written to:"
Write-Host "  $windowsConfig"
Write-Host "  $gitBashConfig"
Write-Host "`nGit Bash HOME used: $GitBashHome"
