# 更新日志

格式参考 [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/)，版本号遵循 [语义化版本](https://semver.org/lang/zh-CN/)。

## [Unreleased]

## [0.1.0] - 2026-12-29

### 新增
- `scripts/01-install-ollama.ps1`：下载并安装 Ollama，幂等，等待 11434 端口就绪
- `scripts/02-pull-models.ps1`：按清单拉取模型，失败重试一次后继续
- `scripts/03-check-env.ps1`：环境体检，输出可直接贴 issue
- `scripts/04-start-openwebui.ps1`：Docker 启动 Open WebUI
- `docs/`：常见问题、GitHub 访问排障、模型选型速查
- 初始 README、MIT 许可、issue 模板
