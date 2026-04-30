#!/usr/bin/env bash
set -euo pipefail

powershell.exe -NoProfile -Command '$PSVersionTable.PSVersion.ToString(); $PSVersionTable.PSEdition'
powershell.exe -NoProfile -Command 'Get-ChildItem E:/install/PowerShell/7 -Filter *.exe | Select-Object -First 2 -ExpandProperty Name'
powershell.exe -NoProfile -Command '$obj = @{name="Zhang San"; path="E:/install/PowerShell/7"}; $obj | ConvertTo-Json -Compress; "中文/a/b"'
