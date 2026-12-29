# ollama-cn-setup

在 Windows 上把本地大模型环境一次装好：**Ollama + 常用模型 + Open WebUI 网页界面**，附国内网络环境下的排障记录。

[![stars](https://img.shields.io/github/stars/01316/ollama-cn-setup?style=flat)](https://github.com/01316/ollama-cn-setup/stargazers)
[![issues](https://img.shields.io/github/issues/01316/ollama-cn-setup)](https://github.com/01316/ollama-cn-setup/issues)
[![last commit](https://img.shields.io/github/last-commit/01316/ollama-cn-setup)](https://github.com/01316/ollama-cn-setup/commits/main)
[![platform](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6?logo=windows&logoColor=white)](#环境要求)
[![powershell](https://img.shields.io/badge/PowerShell-7%2B-5391FE?logo=powershell&logoColor=white)](#环境要求)
[![license](https://img.shields.io/badge/license-MIT-green)](LICENSE)

## 为什么做这个

想在本机跑大模型的人，卡住的地方通常不是模型本身，而是这几步：

- 装完 Ollama 不知道该拉哪个模型、自己显卡够不够
- 命令行能对话，但家里其他人不会敲命令
- 国内网络下 `ollama.com`、`github.com` 时通时不通，脚本下载到一半断掉

这个仓库把这套流程整理成**可重复执行的 PowerShell 脚本 + 中文文档**：每一步都能单独跑、单独排查，失败后重跑不会把已完成的步骤再走一遍。

## 环境要求

| 项目 | 要求 | 说明 |
| --- | --- | --- |
| 系统 | Windows 10 / 11 | 脚本用 PowerShell 7 编写，未在 PowerShell 5.1 上验证 |
| PowerShell | 7.0 以上 | `pwsh -v` 可查；没有就先 `winget install Microsoft.PowerShell` |
| 磁盘 | ≥ 20 GB 空闲 | 7B 量化模型约 5 GB，加上安装包与缓存 |
| 显卡 | 可选 | 无独显也能跑，只是速度按 CPU 算；显存 ≥ 8 GB 时 7B 模型体验较好 |
| Docker | 可选 | 只有网页界面（第 4 步）需要 |

## 30 秒上手

```powershell
git clone https://github.com/01316/ollama-cn-setup.git
cd ollama-cn-setup

# 1. 装 Ollama（已装则自动跳过）
pwsh -ExecutionPolicy Bypass -File .\scripts\01-install-ollama.ps1

# 2. 拉模型（先拉个小的验证链路）
pwsh -ExecutionPolicy Bypass -File .\scripts\02-pull-models.ps1 -Models qwen2.5:3b

# 3. 体检：版本、端口、显存、磁盘、外网连通性
pwsh -ExecutionPolicy Bypass -File .\scripts\03-check-env.ps1

# 4. 可选：网页界面（需要 Docker Desktop）
pwsh -ExecutionPolicy Bypass -File .\scripts\04-start-openwebui.ps1
```

脚本跑完，`ollama run qwen2.5:3b` 就能开始对话；第 4 步完成后浏览器打开 <http://127.0.0.1:3000>，首次注册的账号即为管理员。

## 脚本说明

| 脚本 | 作用 | 幂等性 | 关键参数 |
| --- | --- | --- | --- |
| `01-install-ollama.ps1` | 下载官方安装包、安装、等待 `11434` 端口就绪 | 已安装则跳过；安装包已存在且体积正常则复用 | `-Force` 覆盖安装、`-TimeoutSeconds` 等待上限（默认 120） |
| `02-pull-models.ps1` | 按清单拉模型，单个失败重试一次后继续下一个 | 已下载的模型层走缓存，不会重复下载 | `-Models a,b`、`-List .\models.txt` |
| `03-check-env.ps1` | 环境体检，输出可直接粘进 issue | 只读，不修改任何配置 | 无 |
| `04-start-openwebui.ps1` | 用 Docker 启动 Open WebUI 并连本机 Ollama | 同名容器先删除再重建 | `-Port`（默认 3000）、`-DataDir` |

### 体检输出示例

```
项目                结果                                     状态
操作系统            Microsoft Windows 11 专业版 10.0.26100    OK
PowerShell          7.4.6                                    OK
Ollama              0.13.x                                   OK
服务端口 11434      可连接                                   OK
GPU / 显存 / 驱动   NVIDIA GeForce RTX 4060, 8188 MiB, ...   OK
可用磁盘（模型盘）  118.7 GB                                 OK
已下载模型          qwen2.5:3b (1.9 GB)                      OK
连通 ollama.com:443 可达                                     OK
连通 github.com:443 可达                                     OK
```

> 端口探测用 3 秒超时的 TCP 连接实现，不依赖 `Test-NetConnection`，在受限网络下不会挂住几分钟。

## 目录结构

```
.
├─ README.md
├─ LICENSE                      MIT
├─ .gitignore                   排除模型文件、安装包、密钥
├─ .gitattributes               脚本 CRLF / 文本 LF
├─ CONTRIBUTING.md
├─ CHANGELOG.md
├─ models.txt                   模型清单样例
├─ 收尾清单.md                  上线后待办（About、Topics、本地 git）
├─ scripts/
│  ├─ 01-install-ollama.ps1
│  ├─ 02-pull-models.ps1
│  ├─ 03-check-env.ps1
│  └─ 04-start-openwebui.ps1
├─ docs/
│  ├─ 常见问题.md
│  ├─ GitHub-访问排障.md
│  └─ 模型选型.md
└─ .github/
   ├─ ISSUE_TEMPLATE/
   └─ workflows/check.yml      PowerShell 语法检查
```

## 常见问题

- 命令行找不到 `ollama`、拉模型卡在 `pulling manifest`、网页打不开 → [`docs/常见问题.md`](docs/常见问题.md)
- `github.com` / `ollama.com` 通不了、请求被重置 → [`docs/GitHub-访问排障.md`](docs/GitHub-访问排障.md)
- 该拉哪个模型、显存够不够 → [`docs/模型选型.md`](docs/模型选型.md)

## 踩过的坑

1. **拉模型卡在 `pulling manifest`**：九成是网络，不是模型太大。换手机热点试一次就能确认。
2. **显存不足不会报错，只是变慢**：Ollama 会静默把层放到 CPU 跑。对话时开任务管理器看 GPU 占用，长期 0% 就是纯 CPU 在算。
3. **2 GB 显存的老卡**（如 GTX 750）：7B 模型只能全 CPU，建议主力用 1.5B / 3B，7B 当慢速高质量档。
4. **Edge 的「安全 DNS」能救被污染的解析，救不了链路抖动**：解析正确但请求仍超时，属运营商路径问题，等一两分钟刷新通常自愈。

## 路线图

- [x] 四个核心脚本 + 中文文档
- [x] 环境体检输出可直接用于 issue
- [ ] 支持把模型目录改到非系统盘（`OLLAMA_MODELS`）
- [ ] 离线安装包校验（SHA256 记录在 `docs/`）
- [ ] Linux / macOS 版本脚本

## 贡献

欢迎提 issue 报环境差异：系统版本、显卡型号与显存、执行命令、报错原文，比「装不上」有用得多。流程见 [`CONTRIBUTING.md`](CONTRIBUTING.md)。

## 许可

[MIT](LICENSE) © 2026 wk-悟空方舟

## 免责声明

脚本只做安装、拉模型、启动容器，**不修改系统 DNS、hosts 或代理设置**。模型输出内容由用户自行判断与负责；请遵守所用模型的许可条款。
