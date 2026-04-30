# wsl-pwsh7-shim

一组 WSL shim，让 `powershell.exe` 和 `pwsh.exe` 默认调用 Windows 侧 PowerShell 7，并减少 WSL 调 Windows 命令时的转义问题。

适合在 WSL、Codex、Claude Code、CI 脚本或其他 Linux 侧自动化里执行 Windows PowerShell 命令。

## 问题

WSL 里执行 Windows PowerShell，会穿过多层解析：

- Bash 先解析 `|`、`;`、`$`、引号、重定向和命令替换。
- WSL interop 再把参数传给 Windows 进程。
- `cmd.exe /c` 和 PowerShell 又会再次解析命令。

所以一旦命令里有 PowerShell 变量、管道、JSON、Windows 路径或中文输出，就很容易因为转义出错。

## 方案

把 Linux 侧的 `powershell.exe` 和 `pwsh.exe` shim 放到 `PATH` 前面。

shim 遇到 `-Command` 时会：

1. 收集 PowerShell 脚本文本。
2. 自动加上 UTF-8 控制台输出设置。
3. 把脚本按 PowerShell 要求转成 UTF-16LE Base64。
4. 用 Windows PowerShell 7 的 `-EncodedCommand` 执行。

这样大部分 Bash、WSL interop、`cmd.exe`、PowerShell 之间的引号和特殊字符问题都会被绕开。

## 安装

Windows 侧建议已经能直接执行 `pwsh.exe`。

```bash
git clone https://github.com/<your-account>/wsl-pwsh7-shim.git
cd wsl-pwsh7-shim
./install.sh
```

确保 `$HOME/.local/bin` 在 WSL 的 `PATH` 前面：

```bash
export PATH="$HOME/.local/bin:$PATH"
```

如果 Windows 侧 `pwsh.exe` 不在 `PATH`，可以指定命令或不带空格的路径：

```bash
./install.sh --pwsh-cmd 'E:/install/PowerShell/7/pwsh.exe'
```

也可以运行时覆盖：

```bash
WSL_PWSH7_CMD='E:/install/PowerShell/7/pwsh.exe' powershell.exe -NoProfile -Command '$PSVersionTable.PSVersion'
```

## 用法

优先用单引号包住整个 `-Command` 脚本，避免 Bash 提前展开 PowerShell 变量：

```bash
powershell.exe -NoProfile -Command '$PSVersionTable.PSVersion.ToString(); $PSVersionTable.PSEdition'
```

管道、分号、JSON 双引号、正斜杠 Windows 路径、中文输出都可以正常处理：

```bash
powershell.exe -NoProfile -Command '$obj = @{name="张三"; path="E:/install/PowerShell/7"}; $obj | ConvertTo-Json -Compress; "中文/a/b"'
```

```bash
powershell.exe -NoProfile -Command 'Get-ChildItem E:/install/PowerShell/7 -Filter *.exe | Select-Object -First 2 -ExpandProperty Name'
```

## 使用规则

- 尽量用单引号包住 `-Command` 后面的整段 PowerShell 脚本。
- 把 Bash 特殊字符留在引号里面：`|`、`;`、`&`、`<`、`>`、`$()`、反引号。
- 如果脚本里本身有大量单引号或很多行，写一个临时 `.ps1` 文件放到 Windows 挂载目录，再用 PowerShell 7 的 `-File` 执行。
- Windows 侧优先用 `pwsh.exe`，这样可以避免 `C:/Program Files/...` 这种带空格路径经过 `cmd.exe /c` 时继续转义。
- 如果当前 WSL 目录是 `/tmp` 或 `/home` 这类 Linux 原生路径，shim 会从 Windows 挂载目录启动 `cmd.exe`，避免 UNC 当前目录警告。

## 限制

- 这不是安全边界，只是改变命令传递方式。
- 非 `-Command` 模式基本透传，仍然可能遇到普通 `cmd.exe` 转义规则。
- 在部分 WSL/沙箱环境里，把 stdin 或 heredoc 直接管给 Windows 进程不稳定。优先用 `-Command` 或 `.ps1` 文件。
- 如果 Windows 侧 `pwsh.exe` 不在 `PATH`，建议配置 `WSL_PWSH7_CMD` 为不带空格的路径。

## 背景资料

- PowerShell `pwsh` 命令行选项，包括 `-EncodedCommand`：https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_pwsh
- WSL Windows/Linux 命令互操作说明：https://learn.microsoft.com/windows/wsl/filesystems#interop-between-windows-and-linux-commands

## 许可证

MIT
