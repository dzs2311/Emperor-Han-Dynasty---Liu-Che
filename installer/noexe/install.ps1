#requires -Version 5.1
<#
大汉帝国 · 刘彻 免 EXE 安装器（PowerShell 5.1）

只使用 Windows 自带的 PowerShell 和 .NET ZipFile：
  * 不启动外部 exe / 7z；
  * 不写注册表、不请求管理员权限；
  * 把公共载荷与所选版本覆盖层解压到 MODS 下的目标文件夹。
#>
[CmdletBinding()]
param(
    [ValidateSet('font', 'image')]
    [string]$Variant = '',
    [string]$ModsDir = '',
    [switch]$Yes
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

$AppVersion = 'V11 alpha2'
$ModFolder = '大汉帝国 - 刘彻 (v 11)'
$Label = @{ font = '高清字体版'; image = '贴图兼容版' }
$Base = Split-Path -Parent $MyInvocation.MyCommand.Path

function Write-Step([string]$Message) {
    Write-Host $Message
}

try {
    Write-Host '==============================================' -ForegroundColor Cyan
    Write-Host (" 大汉帝国 · 刘彻 {0} 免EXE安装器" -f $AppVersion) -ForegroundColor Cyan
    Write-Host '==============================================' -ForegroundColor Cyan
    Write-Host ''

    $Payloads = @{
        common = Join-Path $Base 'payload_common.zip'
        font   = Join-Path $Base 'payload_font_overlay.zip'
        image  = Join-Path $Base 'payload_image_overlay.zip'
    }
    foreach ($p in $Payloads.Values) {
        if (-not (Test-Path -LiteralPath $p)) {
            throw ("安装包缺少载荷：{0}" -f (Split-Path -Leaf $p))
        }
    }

    if (Get-Process -Name 'CivilizationV_DX11' -ErrorAction SilentlyContinue) {
        throw '检测到 Civilization V (DX11) 正在运行，请先退出游戏再安装。'
    }

    if (-not $ModsDir) {
        $docs = [Environment]::GetFolderPath('MyDocuments')
        if (-not $docs) {
            throw '无法定位“文档”目录，请用 -ModsDir 手动指定 MODS 目录。'
        }
        $ModsDir = Join-Path $docs 'My Games\Sid Meier''s Civilization 5\MODS'
    }

    Write-Step ("安装目录：{0}" -f $ModsDir)
    if (-not $Variant) {
        Write-Host ''
        Write-Host '请选择要安装的版本：'
        Write-Host '  [1] 高清字体版（默认；需要预烘焙中文字库）'
        Write-Host '  [2] 贴图兼容版（备用；不依赖字库）'
        if ($Yes) {
            $Variant = 'font'
        } else {
            $answer = Read-Host '请输入 1 或 2（直接回车 = 1）'
            if ($answer -eq '2') { $Variant = 'image' } else { $Variant = 'font' }
        }
    }

    $target = Join-Path $ModsDir $ModFolder
    $tmp = Join-Path $ModsDir ('_han_install_tmp_' + $PID)
    if (Test-Path -LiteralPath $tmp) {
        Remove-Item -LiteralPath $tmp -Recurse -Force
    }
    New-Item -ItemType Directory -Path $ModsDir -Force | Out-Null
    New-Item -ItemType Directory -Path $tmp -Force | Out-Null

    Write-Host ''
    Write-Step ("开始安装：{0} · {1}" -f $AppVersion, $Label[$Variant])
    Write-Step ("目标目录：{0}" -f $target)

    $backup = $null
    try {
        foreach ($zipPath in @($Payloads.common, $Payloads[$Variant])) {
            Write-Step ("解压 {0} ..." -f (Split-Path -Leaf $zipPath))
            [System.IO.Compression.ZipFile]::ExtractToDirectory($zipPath, $tmp)
        }
        if (-not (Test-Path -LiteralPath (Join-Path $tmp 'UI\HanEvents.lua'))) {
            throw '安装载荷不完整：缺少 UI\HanEvents.lua。'
        }

        $info = "大汉帝国 - 刘彻 {0}`r`n安装版本：{1}`r`n安装时间：{2}`r`n" -f $AppVersion, $Label[$Variant], (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
        [System.IO.File]::WriteAllText((Join-Path $tmp '安装信息.txt'), $info, (New-Object System.Text.UTF8Encoding($false)))

        if (Test-Path -LiteralPath $target) {
            $localRoot = if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { $env:TEMP }
            $backupRoot = Join-Path $localRoot 'HanLiucheInstaller\backup'
            New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null
            $backup = Join-Path $backupRoot ('backup_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
            if (Test-Path -LiteralPath $backup) {
                $backup = $backup + '_' + $PID
            }
            Write-Step ("备份原有版本到：{0}" -f $backup)
            Move-Item -LiteralPath $target -Destination $backup
            Get-ChildItem -LiteralPath $backupRoot -Directory |
                Sort-Object LastWriteTime -Descending |
                Select-Object -Skip 3 |
                ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
        }

        Move-Item -LiteralPath $tmp -Destination $target

        # 与图形安装器相同的安装后校验
        $xml = Get-Content -LiteralPath (Join-Path $target 'UI\HanEvents.xml') -Raw -Encoding UTF8
        if ($xml -match '<Label') {
            $got = 'font'
        } elseif ($xml -match '<Image') {
            $got = 'image'
        } else {
            $got = ''
        }
        if ($got -ne $Variant) {
            throw ("安装后校验失败：期望 {0}，实际 {1}" -f $Variant, $got)
        }

        Write-Host ''
        Write-Host ("安装完成：{0} · {1}" -f $AppVersion, $Label[$Variant]) -ForegroundColor Green
        Write-Host '请启动 Civilization V，在「模组」中启用「大汉帝国 - 刘彻」后进入游戏。'
        exit 0
    } catch {
        if (Test-Path -LiteralPath $tmp) {
            Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
        }
        if ($backup -and (Test-Path -LiteralPath $backup) -and -not (Test-Path -LiteralPath $target)) {
            Move-Item -LiteralPath $backup -Destination $target -ErrorAction SilentlyContinue
        }
        throw
    }
} catch {
    Write-Host ''
    Write-Host ("安装失败：{0}" -f $_.Exception.Message) -ForegroundColor Red
    exit 1
}
