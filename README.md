# wsl-pwsh7-shim

Small WSL shims that make `powershell.exe` and `pwsh.exe` run Windows PowerShell 7 with fewer quoting problems.

This is useful when a Linux shell, Codex, Claude Code, CI scripts, or other WSL-side automation needs to run Windows-side PowerShell commands.

## Problem

Running Windows PowerShell from WSL crosses multiple parsers:

- Bash parses `|`, `;`, `$`, quotes, redirects, and command substitutions first.
- WSL interop then passes arguments to a Windows process.
- `cmd.exe /c` and PowerShell parse the command again.

That makes commands with PowerShell variables, pipes, JSON strings, Windows paths, or non-ASCII output easy to break.

## Approach

The shim puts Linux-side `powershell.exe` and `pwsh.exe` scripts earlier in `PATH`.

When it sees `-Command`, it:

1. Collects the PowerShell script text.
2. Prefixes UTF-8 console output.
3. Encodes the script as UTF-16LE Base64.
4. Runs Windows PowerShell 7 via `-EncodedCommand`.

This avoids most quote and metacharacter issues between Bash, WSL interop, `cmd.exe`, and PowerShell.

## Install

PowerShell 7 should be available on the Windows side as `pwsh.exe`.

```bash
git clone https://github.com/<your-account>/wsl-pwsh7-shim.git
cd wsl-pwsh7-shim
./install.sh
```

Make sure `$HOME/.local/bin` is before Windows-mounted paths in WSL:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

If your Windows `pwsh.exe` is not in `PATH`, set a command name or no-space path:

```bash
./install.sh --pwsh-cmd 'E:/install/PowerShell/7/pwsh.exe'
```

You can also override at runtime:

```bash
WSL_PWSH7_CMD='E:/install/PowerShell/7/pwsh.exe' powershell.exe -NoProfile -Command '$PSVersionTable.PSVersion'
```

## Usage

Prefer single quotes around the whole `-Command` script, so Bash does not expand PowerShell variables:

```bash
powershell.exe -NoProfile -Command '$PSVersionTable.PSVersion.ToString(); $PSVersionTable.PSEdition'
```

Pipes, semicolons, JSON double quotes, forward-slash Windows paths, and Chinese output work:

```bash
powershell.exe -NoProfile -Command '$obj = @{name="Zhang San"; path="E:/install/PowerShell/7"}; $obj | ConvertTo-Json -Compress'
```

```bash
powershell.exe -NoProfile -Command 'Get-ChildItem E:/install/PowerShell/7 -Filter *.exe | Select-Object -First 2 -ExpandProperty Name'
```

## Rules of thumb

- Wrap the whole PowerShell script after `-Command` in single quotes whenever possible.
- Keep Bash metacharacters inside the quoted script: `|`, `;`, `&`, `<`, `>`, `$()`, and backticks.
- If the script itself needs many single quotes or spans many lines, write a temporary `.ps1` under a Windows-mounted directory and run it with PowerShell 7 `-File`.
- Use `pwsh.exe` on the Windows side when possible. It avoids quoting a `C:/Program Files/...` executable path through `cmd.exe /c`.
- If the current WSL directory is native Linux, for example `/tmp` or `/home`, the shim starts `cmd.exe` from a Windows-mounted fallback directory to avoid UNC current-directory warnings.

## Limitations

- This is not a security boundary. It only changes how commands are transported.
- Non-`-Command` modes are mostly passed through and can still hit normal `cmd.exe` quoting rules.
- Piping stdin or heredocs directly into Windows processes can be unstable in some WSL/sandbox setups. Prefer `-Command` or a `.ps1` file.
- If `pwsh.exe` is not on the Windows `PATH`, use a no-space path or configure `WSL_PWSH7_CMD`.

## Background

- PowerShell `pwsh` command-line options, including `-EncodedCommand`: https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_pwsh
- WSL interop behavior and edge cases: https://learn.microsoft.com/windows/wsl/filesystems#interop-between-windows-and-linux-commands

## License

MIT
