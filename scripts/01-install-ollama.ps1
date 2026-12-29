<#
.SYNOPSIS
    安装 Ollama（Windows），已安装则跳过。

.DESCRIPTION
    1. 检查 ollama 命令是否可用，可用则直接返回；
    2. 下载官方安装包到临时目录（已存在且体积正常则复用）；
    3. 静默启动安装程序并等待完成；
    4. 轮询本地服务端口 11434，确认服务已起。

.PARAMETER Force
    即使检测到已安装，也重新下载安装包并覆盖安装。

.PARAMETER TimeoutSeconds
    等待服务端口就绪的最长秒数，默认 120。

.EXAMPLE
    pwsh -ExecutionPolicy Bypass -File .\scripts\01-install-ollama.ps1

.NOTES
    只使用 Ollama 官方下载地址，不修改 DNS / hosts / 代理设置。
#>
[CmdletBinding()]
param(
    [switch]$Force,
    [int]$TimeoutSeconds = 120
)

$ErrorActionPreference = 'Stop'
$installerUrl = 'https://ollama.com/download/OllamaSetup.exe'
$installerPath = Join-Path $env:TEMP 'OllamaSetup.exe'

function Test-OllamaCommand {
    return [bool](Get-Command ollama -ErrorAction SilentlyContinue)
}

function Test-TcpFast {
    param([string]$TargetHost, [int]$Port, [int]$TimeoutMs = 2000)

    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $task = $client.ConnectAsync($TargetHost, $Port)
        if ($task.Wait($TimeoutMs) -and $client.Connected) { return $true }
        return $false
    }
    catch { return $false }
    finally { $client.Dispose() }
}

function Wait-OllamaPort {
    param([int]$Seconds)

    $deadline = (Get-Date).AddSeconds($Seconds)
    while ((Get-Date) -lt $deadline) {
        if (Test-TcpFast -TargetHost '127.0.0.1' -Port 11434 -TimeoutMs 2000) { return $true }
        Start-Sleep -Seconds 3
    }
    return $false
}

Write-Host '[1/4] 检查是否已安装 Ollama ...'
if ((Test-OllamaCommand) -and (-not $Force)) {
    $ver = (ollama --version) 2>&1 | Out-String
    Write-Host "已安装，跳过。版本信息：$($ver.Trim())"
    return
}

Write-Host '[2/4] 准备安装包 ...'
if ((Test-Path -LiteralPath $installerPath) -and ((Get-Item -LiteralPath $installerPath).Length -gt 10MB) -and (-not $Force)) {
    Write-Host "复用已有安装包：$installerPath"
}
else {
    Write-Host "下载 $installerUrl"
    Invoke-WebRequest -Uri $installerUrl -OutFile $installerPath -TimeoutSec 300
    $size = [math]::Round((Get-Item -LiteralPath $installerPath).Length / 1MB, 1)
    Write-Host "下载完成：$installerPath（$size MB）"
}

Write-Host '[3/4] 运行安装程序 ...'
$proc = Start-Process -FilePath $installerPath -PassThru
$proc.WaitForExit()
Write-Host "安装程序退出码：$($proc.ExitCode)"

Write-Host '[4/4] 等待本地服务 127.0.0.1:11434 ...'
if (Wait-OllamaPort -Seconds $TimeoutSeconds) {
    Write-Host '完成：Ollama 服务已就绪。下一步可执行 02-pull-models.ps1'
}
else {
    Write-Warning "端口 11434 在 $TimeoutSeconds 秒内未就绪，请手动执行 ollama serve 后重试 03-check-env.ps1"
}
