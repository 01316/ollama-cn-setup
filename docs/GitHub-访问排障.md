# 国内网络下访问 GitHub / ollama.com 的排障记录

> 本文只记录**公开、合规且不改系统全局配置**的做法，用于解释脚本下载失败时的现象。

## 现象

- 浏览器打开 `github.com` 报 `ERR_CONNECTION_RESET` 或一直转圈后 `ERR_CONNECTION_TIMED_OUT`
- `ping github.com` 能通，但网页打不开（说明被解析到了错误地址）
- 同一台机器，几分钟前能开、几分钟后打不开（链路抖动，非本地设置变化）

## 第 1 步：判断是解析被污染还是链路问题

```powershell
# 看本机拿到的地址
Resolve-DnsName github.com -Type A

# 走公共 DNS 对照（阿里 / 腾讯）
(Invoke-RestMethod 'https://dns.alidns.com/resolve?name=github.com&type=A' -Headers @{accept='application/dns-json'}).Answer
(Invoke-RestMethod 'https://doh.pub/dns-query?name=github.com&type=A' -Headers @{accept='application/dns-json'}).Answer
```

三者不一致时，说明本机（路由器）DNS 给的是错地址，属于**解析污染**。

## 第 2 步：验证拿到的 IP 是否真的能连

```powershell
Test-NetConnection <上面查到的IP> -Port 443 -InformationLevel Quiet
```

端口通不等于网页能开，TLS 阶段也可能被中断。可以再补一次带 Host 头的探测：

```powershell
try { (Invoke-WebRequest "https://<IP>/" -Headers @{Host='github.com'} -SkipCertificateCheck -Method Head -TimeoutSec 15).StatusCode }
catch { $_.Exception.Message }
```

## 第 3 步：用浏览器自带的安全 DNS（推荐，改动最小）

以 Microsoft Edge 为例：

1. `edge://settings/privacy/security`
2. 打开「使用安全的 DNS」
3. 选「请选择服务提供商」，填 `https://dns.alidns.com/dns-query`
4. 重开标签页再访问

这个开关只影响该浏览器，不动系统 DNS、不动 hosts，也不需要管理员权限。

## 已知边界

- 换 DoH 只能解决**解析污染**，解决不了**运营商路径限速/重置**。表现为：解析地址正确、端口可达，但 HTTPS 请求仍超时，且时好时坏
- 遇到这种情况，等 1–2 分钟刷新通常自行恢复；也可临时切到 `https://doh.pub/dns-query` 对比
- 本文不涉及任何第三方代理、VPN 或 hosts 修改方案

## 对脚本的影响

`01-install-ollama.ps1` 下载安装包失败时，会留下半成品文件。处理方式：

```powershell
Remove-Item "$env:TEMP\OllamaSetup.exe" -Force -ErrorAction SilentlyContinue
# 网络恢复后重跑脚本
```

模型下载同理：失败的模型不在本地缓存，重跑 `02-pull-models.ps1` 即可，已完成的模型不会重复下载。
