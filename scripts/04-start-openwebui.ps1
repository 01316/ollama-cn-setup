<#
.SYNOPSIS
    用 Docker 启动 Open WebUI，给本机 Ollama 套一个网页对话界面。

.DESCRIPTION
    - 端口 3000，数据卷持久化到仓库外目录（默认 $env:USERPROFILE\open-webui-data）
    - 容器内通过 host.docker.internal 访问宿主机 Ollama
    - 已存在同名容器则先停止再重建，保证配置一致

.PARAMETER Port
    宿主机端口，默认 3000。

.PARAMETER DataDir
    数据目录，默认 $env:USERPROFILE\open-webui-data。

.EXAMPLE
    pwsh -ExecutionPolicy Bypass -File .\scripts\04-start-openwebui.ps1
#>
[CmdletBinding()]
param(
    [int]$Port = 3000,
    [string]$DataDir = (Join-Path $env:USERPROFILE 'open-webui-data')
)

$ErrorActionPreference = 'Stop'
$name = 'open-webui'

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    throw '未找到 docker 命令。需要先安装并启动 Docker Desktop（可选步骤，不影响 Ollama 本身使用）。'
}

$info = (docker info 2>&1 | Out-String)
if ($LASTEXITCODE -ne 0) { throw "Docker 未运行：$info" }
if ($info -match 'OSType:\s+windows') { throw '当前 Docker 为 Windows 容器模式，请切换到 Linux 容器模式后重试。' }

if (-not (Test-Path -LiteralPath $DataDir)) { New-Item -ItemType Directory -Path $DataDir | Out-Null }

$existing = (docker ps -a --filter "name=^/$name$" --format '{{.Names}}') 2>&1 | Out-String
if ($existing.Trim()) {
    Write-Host "移除已有容器 $name ..."
    docker rm -f $name | Out-Null
}

Write-Host "启动容器，端口 $Port，数据目录 $DataDir ..."
docker run -d `
    --name $name `
    -p "${Port}:8080" `
    --add-host host.docker.internal:host-gateway `
    -v "${DataDir}:/app/backend/data" `
    -e OLLAMA_BASE_URL=http://host.docker.internal:11434 `
    --restart unless-stopped `
    ghcr.io/open-webui/open-webui:main | Out-Null

Write-Host "完成。浏览器打开 http://127.0.0.1:$Port （首次注册的账号即为管理员）"
