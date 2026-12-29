# 贡献指南

## 报问题比提需求更有用

提 issue 前先跑一次体检脚本，把输出整段贴上来：

```powershell
pwsh -ExecutionPolicy Bypass -File .\scripts\03-check-env.ps1
```

只写「装不上」「很慢」很难定位。有用的描述是：系统版本、显卡型号与显存、执行的命令、报错原文（截图不如文字，方便检索）。

## 提交代码

1. Fork 本仓库，从 `main` 拉分支：`git switch -c fix/xxx`
2. 脚本保持**幂等**：重复执行不得产生副作用，不覆盖用户已有的模型与配置
3. 不引入需要管理员权限的全局修改（系统 DNS、hosts、代理），这类改动请只写进文档说明
4. 提交前本地跑一遍：
   ```powershell
   pwsh -NoProfile -Command "Get-ChildItem .\scripts\*.ps1 | ForEach-Object { \$null = [scriptblock]::Create((Get-Content \$_.FullName -Raw)) }"
   ```
5. PR 描述里写清「改了什么、为什么、怎么验证」

## 文档

中文为主，命令与参数用英文。新增排障条目请附最小复现步骤，不要只写结论。
