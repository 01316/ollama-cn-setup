<#
.SYNOPSIS
    本地大模型环境体检：版本、服务端口、显存、磁盘、模型清单、外网连通性。

.DESCRIPTION
    输出一份人类可读的检查结果，供提 issue 时直接粘贴，避免反复询问环境信息。

.EXAMPLE
    pwsh -ExecutionPolicy Bypass -File .\scripts\03-check-env.ps1
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Continue'
$rows = @()

function Add-Row {
    param([string]$Item, [string]$Value, [string]$State)
    $script:rows += [pscustomobject]@{ 项目 = $Item; 结果 = $Value; 状态 = $State }
}

# 快速端口探测：三次握手 3 秒超时，避免 Test-NetConnection 在受限网络上长时间挂起
function Test-TcpFast {
    param([string]$TargetHost, [int]$Port, [int]$TimeoutMs = 3000)

    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $task = $client.ConnectAsync($TargetHost, $Port)
        if ($task.Wait($TimeoutMs) -and $client.Connected) { return $true }
        return $false
    }
    catch { return $false }
    finally { $client.Dispose() }
}

# 系统
$os = Get-CimInstance -ClassName Win32_OperatingSystem
Add-Row '操作系统' "$($os.Caption) $($os.Version)" 'OK'
Add-Row 'PowerShell' $($PSVersionTable.PSVersion.ToString()) $(if ($PSVersionTable.PSVersion.Major -ge 7) { 'OK' } else { '过低，建议装 pwsh 7' })

# Ollama
if (Get-Command ollama -ErrorAction SilentlyContinue) {
    $ver = (ollama --version) 2>&1 | Out-String
    Add-Row 'Ollama' $ver.Trim() 'OK'
}
else {
    Add-Row 'Ollama' '未安装或不在 PATH' '缺失'
}

$portOk = Test-TcpFast -TargetHost '127.0.0.1' -Port 11434 -TimeoutMs 2000
Add-Row '服务端口 11434' $(if ($portOk) { '可连接' } else { '不可连接' }) $(if ($portOk) { 'OK' } else { '异常，尝试 ollama serve' })

# 显卡与显存（NVIDIA 优先）
$nvidia = Get-Command nvidia-smi -ErrorAction SilentlyContinue
if ($nvidia) {
    $gpu = (nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader) 2>&1 | Out-String
    Add-Row 'GPU / 显存 / 驱动' $gpu.Trim() 'OK'
}
else {
    $vc = Get-CimInstance -ClassName Win32_VideoController | Select-Object -First 1
    Add-Row 'GPU' "$($vc.Name)（未检测到 nvidia-smi，可能为核显或 AMD）" '注意'
}

# 磁盘（模型默认落盘到用户目录）
$free = [math]::Round((Get-PSDrive -Name ($env:USERPROFILE.Substring(0, 1))).Free / 1GB, 1)
Add-Row '可用磁盘（模型盘）' "$free GB" $(if ($free -ge 20) { 'OK' } else { '偏小，7B 模型建议 ≥20 GB' })

# 已下载模型（服务未运行时 ollama list 会长时间等待，跳过以免本脚本挂住）
if (-not $portOk) {
    Add-Row '已下载模型' '服务未运行，跳过清单查询' '跳过'
}
else {
    $list = (ollama list) 2>&1 | Out-String
    Add-Row '已下载模型' ($list.Trim() -replace '\s+', ' ') 'OK'
}

# 外网连通性
foreach ($target in @('ollama.com', 'github.com')) {
    $c = Test-TcpFast -TargetHost $target -Port 443 -TimeoutMs 4000
    Add-Row "连通 ${target}:443" $(if ($c) { '可达' } else { '不可达' }) $(if ($c) { 'OK' } else { '网络受限，见 docs/GitHub-访问排障.md' })
}

$rows | Format-Table -AutoSize | Out-String -Width 200 | Write-Host
Write-Host '把上面的整段输出贴到 issue 里即可。'
