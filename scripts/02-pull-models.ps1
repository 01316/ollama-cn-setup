<#
.SYNOPSIS
    按清单拉取 Ollama 模型，失败重试一次后继续下一个。

.PARAMETER Models
    模型清单，可传多个，例如 -Models qwen2.5:7b,llama3.1:8b

.PARAMETER List
    从文件读取清单，每行一个模型名（# 开头为注释）。

.EXAMPLE
    pwsh -ExecutionPolicy Bypass -File .\scripts\02-pull-models.ps1 -Models qwen2.5:7b

.EXAMPLE
    pwsh -ExecutionPolicy Bypass -File .\scripts\02-pull-models.ps1 -List .\models.txt

.NOTES
    只从 Ollama 官方模型库拉取；体积较大，请先确认磁盘余量（03-check-env.ps1 会检查）。
#>
[CmdletBinding()]
param(
    [string[]]$Models,
    [string]$List
)

$ErrorActionPreference = 'Stop'

function Resolve-ModelList {
    param([string[]]$Inline, [string]$File)

    $result = @()
    if ($Inline) { $result += $Inline }
    if ($File) {
        if (-not (Test-Path -LiteralPath $File)) { throw "清单文件不存在：$File" }
        $lines = Get-Content -LiteralPath $File -Encoding UTF8
        $result += ($lines | Where-Object { $_.Trim() -and -not $_.Trim().StartsWith('#') } | ForEach-Object { $_.Trim() })
    }
    return ($result | Select-Object -Unique)
}

$targets = Resolve-ModelList -Inline $Models -File $List
if (-not $targets -or $targets.Count -eq 0) {
    throw '没有要拉取的模型。用法：-Models qwen2.5:7b 或 -List .\models.txt'
}

if (-not (Get-Command ollama -ErrorAction SilentlyContinue)) {
    throw '未找到 ollama 命令，请先执行 01-install-ollama.ps1'
}

Write-Host "共 $($targets.Count) 个模型：$($targets -join ', ')"
$failed = @()

foreach ($m in $targets) {
    $attempt = 0
    $done = $false
    while (($attempt -lt 2) -and (-not $done)) {
        $attempt++
        Write-Host "[$m] 第 $attempt 次拉取 ..."
        & ollama pull $m
        if ($LASTEXITCODE -eq 0) {
            $done = $true
            Write-Host "[$m] 完成"
        }
        else {
            Write-Warning "[$m] 失败，退出码 $LASTEXITCODE"
        }
    }
    if (-not $done) { $failed += $m }
}

Write-Host ''
& ollama list
if ($failed.Count -gt 0) {
    Write-Warning "以下模型未成功：$($failed -join ', ')。多为网络问题，可稍后重跑本脚本（已完成的模型会自动复用缓存）。"
}
