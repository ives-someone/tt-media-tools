<#
Copyright (c) 2026 IVES
本项目采用 GPL-3.0 开源协议，详见仓库根目录 LICENSE

============================================================
install.ps1
TT_Media_Tools 环境管理（由 install.bat 调用，也可直接运行）

职责：
  1. 把工具目录加入 / 移出【用户 PATH】
  2. 检查 ffprobe.exe 是否可用，缺失时给出下载指引
  3. 若用户把 ffprobe.exe 放在 tools\ 目录，自动把 tools\ 加入 PATH

版本：v2.4（2026-12-08）
  v2.0 加入 ffprobe 检测与 tools 目录支持
  v2.1 界面统一到 ui.ps1（标题块 + col_a_* + Arrow-Menu 单键菜单），
       去掉 Read-Host 回车交互；ui.ps1 缺失时降级为单键读取。
  v2.2 增加 ffmpeg 检测与提示：菜单 6 的视频合并 / 转码需要
       ffmpeg.exe + ffprobe.exe，两者缺一不可。
  v2.3 启动时批量解除脚本的“网络下载”标记（MOTW），
       解决从 GitHub 下载 zip 后 RemoteSigned 拒绝运行的问题。
  v2.4 菜单新增 [3] 用 winget 安装 FFmpeg（Gyan.FFmpeg，含 ffmpeg + ffprobe），
       装完自动刷新当前会话 PATH 并重新检测；实现放在 modules\common\common.ps1。
============================================================
#>

$ErrorActionPreference = 'Stop'

$ToolDir  = Split-Path -Parent $MyInvocation.MyCommand.Path
$ToolsDir = Join-Path $ToolDir 'tools'
$ModulesDir = Join-Path $ToolDir 'modules'
$UiPath   = Join-Path $ToolDir 'modules\ui\ui.ps1'

# ------------------------------------------------------------
# 解除“网络下载”标记（MOTW）
# 从 GitHub 下载 zip 解压后，脚本会带 Zone.Identifier，
# RemoteSigned 下会被当成未签名脚本拒绝；这里一次性批量解锁。
# 只处理确实带标记的文件，重复运行没有额外写操作。
# ------------------------------------------------------------
$unblockedCount = 0
Get-ChildItem -LiteralPath $ToolDir -Recurse -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Extension -in '.ps1', '.bat', '.cmd', '.psd1', '.psm1' } |
    ForEach-Object {
        if (Get-Item -LiteralPath $_.FullName -Stream Zone.Identifier -ErrorAction SilentlyContinue) {
            try {
                Unblock-File -LiteralPath $_.FullName -ErrorAction Stop
                $unblockedCount++
            } catch { }
        }
    }

# ------------------------------------------------------------
# 加载公共 UI 框架（缺失时降级，不影响核心功能）
# ------------------------------------------------------------
$HasUi = Test-Path -LiteralPath $UiPath
if ($HasUi) {
    . $UiPath
} else {
    # 降级：ui.ps1 缺失时（例如只下载了部分文件），提供与 ui.ps1 同名的基础函数，
    #       让下面的界面代码不必写两套分支，只是失去颜色而已。
    function col_a_title      { param([string]$T) $T }
    function col_a_subtitle   { param([string]$T) $T }
    function col_a_text       { param([string]$T) $T }
    function col_a_text_muted { param([string]$T) $T }
    function col_a_text_gray  { param([string]$T) $T }
    function col_a_success    { param([string]$T) $T }
    function col_a_warning    { param([string]$T) $T }
    function col_a_error      { param([string]$T) $T }
    function col_a_line       { param([string]$T) $T }
    function sep              { param([string]$Char = '=', [int]$Len = 60) $Char * $Len }
    function Clear-Screen     { Clear-Host }
}

# 公共业务逻辑（winget 一键安装等）；文件缺失时不影响其余功能
$CommonPath = Join-Path $ToolDir 'modules\common\common.ps1'
$HasCommon  = Test-Path -LiteralPath $CommonPath
if ($HasCommon) { . $CommonPath }

function Show-Blank {
    if ($HasUi) { Write-Host } else { Write-Host '' }
}

function Wait-Key {
    param([string]$Message = '按任意键继续...')
    if ($HasUi) {
        Wait-AnyKey "`n  $(col_a_text_muted $Message)"
    } else {
        Write-Host ''
        Write-Host "  $Message"
        [void][Console]::ReadKey($true)
    }
}

# ------------------------------------------------------------
# PATH 辅助函数
# ------------------------------------------------------------
function Get-UserPath {
    [Environment]::GetEnvironmentVariable('PATH', 'User')
}

function Set-UserPath {
    param([string]$Value)
    [Environment]::SetEnvironmentVariable('PATH', $Value, 'User')
}

function Test-PathHas {
    param([string]$PathValue, [string]$Entry)
    if ([string]::IsNullOrWhiteSpace($PathValue)) { return $false }
    $e = $Entry.TrimEnd('\')
    foreach ($item in ($PathValue -split ';')) {
        if ([string]::IsNullOrWhiteSpace($item)) { continue }
        if ($item.TrimEnd('\') -ieq $e) { return $true }
    }
    return $false
}

function Add-PathEntry {
    param([string]$Entry)
    $p = Get-UserPath
    if (Test-PathHas -PathValue $p -Entry $Entry) { return $false }
    $new = if ([string]::IsNullOrWhiteSpace($p)) { $Entry } else { $p.TrimEnd(';') + ';' + $Entry }
    Set-UserPath -Value $new
    return $true
}

function Remove-PathEntry {
    param([string]$Entry)
    $p = Get-UserPath
    if ([string]::IsNullOrWhiteSpace($p)) { return $false }
    $e = $Entry.TrimEnd('\')
    $kept = @()
    $removed = $false
    foreach ($item in ($p -split ';')) {
        if ([string]::IsNullOrWhiteSpace($item)) { continue }
        if ($item.TrimEnd('\') -ieq $e) { $removed = $true; continue }
        $kept += $item
    }
    if (-not $removed) { return $false }
    Set-UserPath -Value ($kept -join ';')
    return $true
}

# ------------------------------------------------------------
# ffprobe 检测
# ------------------------------------------------------------
function Get-FfprobeState {
    $cmd = Get-Command ffprobe.exe -ErrorAction SilentlyContinue
    if ($cmd) {
        return [PSCustomObject]@{ Source = 'path'; Detail = $cmd.Source }
    }
    $inTools = Join-Path $ToolsDir 'ffprobe.exe'
    if (Test-Path -LiteralPath $inTools) {
        if (Test-PathHas -PathValue (Get-UserPath) -Entry $ToolsDir) {
            return [PSCustomObject]@{ Source = 'pending'; Detail = '已在 tools\ 并加入 PATH，重开终端后生效' }
        }
        return [PSCustomObject]@{ Source = 'tools'; Detail = $inTools }
    }
    $inRoot = Join-Path $ToolDir 'ffprobe.exe'
    if (Test-Path -LiteralPath $inRoot) {
        return [PSCustomObject]@{ Source = 'tooldir'; Detail = $inRoot }
    }
    return [PSCustomObject]@{ Source = 'none'; Detail = '未找到' }
}

function Get-FfmpegState {
    $cmd = Get-Command ffmpeg.exe -ErrorAction SilentlyContinue
    if ($cmd) {
        return [PSCustomObject]@{ Source = 'path'; Detail = $cmd.Source }
    }
    $inTools = Join-Path $ToolsDir 'ffmpeg.exe'
    if (Test-Path -LiteralPath $inTools) {
        if (Test-PathHas -PathValue (Get-UserPath) -Entry $ToolsDir) {
            return [PSCustomObject]@{ Source = 'pending'; Detail = '已在 tools\ 并加入 PATH，重开终端后生效' }
        }
        return [PSCustomObject]@{ Source = 'tools'; Detail = $inTools }
    }
    $inRoot = Join-Path $ToolDir 'ffmpeg.exe'
    if (Test-Path -LiteralPath $inRoot) {
        return [PSCustomObject]@{ Source = 'tooldir'; Detail = $inRoot }
    }
    return [PSCustomObject]@{ Source = 'none'; Detail = '未找到' }
}

# ffprobe 缺失时的提示；菜单 6 还需要 ffmpeg，这里一并说明
function Show-FfprobeAdvice {
    Write-Host "  $(col_a_line ('-' * 58))"
    Write-Host "  $(col_a_warning '未找到 ffprobe.exe —— 菜单 1 / 2 / 5 / 6 会用到它')"
    Write-Host "  $(col_a_text_muted '菜单 6 的视频合并 / 转码还需要 ffmpeg.exe，两者缺一不可')"
    Show-Blank
    Write-Host "  $(col_a_text '获取方式（任选其一）：')"
    Write-Host "  $(col_a_text_muted '  a）GitHub 构建（国内相对快）：')"
    Write-Host "  $(col_a_text_muted '     https://github.com/BtbN/FFmpeg-Builds/releases/latest')"
    Write-Host "  $(col_a_text_muted '     选 Windows x64 的 GPL static 包，取 bin\ffprobe.exe（菜单 6 还要 ffmpeg.exe）')"
    Write-Host "  $(col_a_text_muted '  b）gyan.dev：https://www.gyan.dev/ffmpeg/builds/')"
    Write-Host "  $(col_a_text_muted '  c）回主菜单选 [3]，用 winget 自动安装（含 ffmpeg + ffprobe）')"
    Show-Blank
    Write-Host "  $(col_a_text '放置位置（推荐）：')"
    Write-Host "  $(col_a_text_muted ('     把 ffprobe.exe / ffmpeg.exe 放到  ' + $ToolsDir))"
    Write-Host "  $(col_a_text_muted '     然后重新运行本菜单的第 1 项，会自动把 tools\ 加入 PATH')"
    Show-Blank
    Write-Host "  $(col_a_text_muted '注意：shared 版本的 ffprobe.exe / ffmpeg.exe 只有几百 KB，')"
    Write-Host "  $(col_a_text_muted '      必须连同 avcodec-*.dll 等一起放入 tools\，否则无法运行。')"
    Write-Host "  $(col_a_line ('-' * 58))"
}

# ------------------------------------------------------------
# 安装
# ------------------------------------------------------------
function Invoke-Install {
    Clear-Screen
    Write-Host ''
    Write-Host ''
    Write-Host "  $(col_a_title '安装 — 将本目录加入用户 PATH')"
    Write-Host "  $(col_a_line (sep))"
    Show-Blank

    $changed = @()

    if (Add-PathEntry -Entry $ToolDir) {
        Write-Host "  $(col_a_success '✓ 已加入用户 PATH：')$(col_a_text $ToolDir)"
        $changed += '工具目录'
    } else {
        Write-Host "  $(col_a_text_muted '· 工具目录已在用户 PATH 中，无需重复添加')"
    }

    # modules 目录：让 maxm.ps1 / top_finder.ps1 等能在任意目录直接执行（AI 驱动的命令依赖这一点）
    if (Add-PathEntry -Entry $ModulesDir) {
        Write-Host "  $(col_a_success '✓ 已把 modules 目录加入用户 PATH：')$(col_a_text $ModulesDir)"
        Write-Host "  $(col_a_text_muted '   这样可在任意文件夹直接执行 maxm.ps1 -Mode B 等命令')"
        $changed += 'modules 目录'
    } else {
        Write-Host "  $(col_a_text_muted '· modules 目录已在用户 PATH 中')"
    }

    $ff = Get-FfprobeState
    switch ($ff.Source) {
        'path' {
            Write-Host "  $(col_a_success '✓ ffprobe 可用：')$(col_a_text $ff.Detail)"
        }
        'tools' {
            if (Add-PathEntry -Entry $ToolsDir) {
                Write-Host "  $(col_a_success '✓ 发现 tools\ffprobe.exe，已把 tools\ 加入用户 PATH')"
                $changed += 'tools 目录'
            } else {
                Write-Host "  $(col_a_text_muted '· tools\ 已在用户 PATH 中')"
            }
        }
        'tooldir' {
            Write-Host "  $(col_a_success '✓ 工具目录内已有 ffprobe.exe（随工具目录一起生效）')"
        }
        default {
            Write-Host "  $(col_a_warning '· 尚未找到 ffprobe.exe')"
            Show-Blank
            Show-FfprobeAdvice
        }
    }

    $fm = Get-FfmpegState
    switch ($fm.Source) {
        'path' {
            Write-Host "  $(col_a_success '✓ ffmpeg 可用：')$(col_a_text $fm.Detail)"
        }
        'tools' {
            if (Add-PathEntry -Entry $ToolsDir) {
                Write-Host "  $(col_a_success '✓ 发现 tools\ffmpeg.exe，已把 tools\ 加入用户 PATH')"
                $changed += 'tools 目录'
            } else {
                Write-Host "  $(col_a_text_muted '· tools\ 已在用户 PATH 中')"
            }
        }
        'tooldir' {
            Write-Host "  $(col_a_success '✓ 工具目录内已有 ffmpeg.exe（随工具目录一起生效）')"
        }
        default {
            Write-Host "  $(col_a_warning '· 尚未找到 ffmpeg.exe（菜单 6 的视频合并 / 转码需要）')"
        }
    }

    $sysPath = [Environment]::GetEnvironmentVariable('PATH', 'Machine')
    if (Test-PathHas -PathValue $sysPath -Entry $ToolDir) {
        Show-Blank
        Write-Host "  $(col_a_warning '注意：该目录同时存在于【系统 PATH】中')"
        Write-Host "  $(col_a_text_muted '       本脚本只改用户变量，系统变量请自行以管理员身份移除')"
    }

    Show-Blank
    Write-Host "  $(col_a_line (sep))"
    if ($changed.Count -gt 0) {
        Write-Host "  $(col_a_success '✅ 安装成功！')"
        Write-Host "  $(col_a_text ('  已修改：' + ($changed -join '、')))"
        Show-Blank
        Write-Host "  $(col_a_text '请【重新打开终端】后生效，之后在任意文件夹输入 tt 即可启动。')"
        Wait-Key '按任意键返回菜单...'
    } else {
        Write-Host "  $(col_a_text_muted '⚪ 无需变更（相关路径已配置）')"
        Wait-Key '按任意键返回菜单...'
    }
}

# ------------------------------------------------------------
# 用 winget 安装 FFmpeg（含 ffprobe）
# ------------------------------------------------------------
function Invoke-WingetInstall {
    Clear-Screen
    Write-Host ''
    Write-Host ''
    Write-Host "  $(col_a_title '安装 FFmpeg — winget install Gyan.FFmpeg')"
    Write-Host "  $(col_a_line (sep))"
    Show-Blank
    Write-Host "  $(col_a_text_muted '将执行：winget install --id Gyan.FFmpeg -e --accept-source-agreements --accept-package-agreements')"
    Write-Host "  $(col_a_text_muted '该包含 ffmpeg.exe 与 ffprobe.exe，约 100+ MB，需要联网。')"
    Show-Blank

    $go = $false
    if ($HasUi) {
        $opts = @(
            @{ Label = '[y]开始安装'; Value = 'yes' }
            @{ Label = '[n]取消'; Value = 'no' }
        )
        $pick = $null
        try { $pick = Select-Horizontal -Options $opts -Prompt '' -InitialIndex 0 } catch { $pick = $null }
        $go = ($pick -eq 'yes')
    } else {
        Write-Host '  继续安装？（Y/N）' -NoNewline
        $go = ((Read-SingleKey) -eq 'Y')
    }

    if (-not $go) {
        Show-Blank
        Write-Host "  $(col_a_text_muted '已取消，未做任何修改。')"
        Wait-Key '按任意键返回菜单...'
        return
    }

    if (-not $HasCommon) {
        Show-Blank
        Write-Host "  $(col_a_error '缺少 modules\common\common.ps1，无法执行自动安装')"
        Wait-Key '按任意键返回菜单...'
        return
    }

    Show-Blank
    Write-Host "  $(col_a_text_muted '开始下载安装，进度见下方 winget 输出...')"
    Show-Blank

    $res = Install-FfmpegWithWinget

    Show-Blank
    Write-Host "  $(col_a_line (sep))"
    if ($res.Ok) {
        Write-Host "  $(col_a_success '✅ 安装完成：')$(col_a_text $res.Message)"
        Show-Blank
        Write-Host "  $(col_a_text '建议重开终端后再运行 tt，PATH 才会对所有新进程生效。')"
    } else {
        Write-Host "  $(col_a_error '❌ 安装未完成：')$(col_a_text_muted $res.Message)"
        Show-Blank
        Show-FfprobeAdvice
    }
    Wait-Key '按任意键返回菜单...'
}

# ------------------------------------------------------------
# 卸载
# ------------------------------------------------------------
function Invoke-Uninstall {
    Clear-Screen
    Write-Host ''
    Write-Host ''
    Write-Host "  $(col_a_title '移除 — 从用户 PATH 中清除本目录')"
    Write-Host "  $(col_a_line (sep))"
    Show-Blank

    $removed = @()

    if (Remove-PathEntry -Entry $ToolDir) {
        Write-Host "  $(col_a_success '✓ 已从用户 PATH 移除工具目录')"
        $removed += '工具目录'
    } else {
        Write-Host "  $(col_a_text_muted '· 用户 PATH 中没有工具目录')"
    }

    if (Remove-PathEntry -Entry $ModulesDir) {
        Write-Host "  $(col_a_success '✓ 已从用户 PATH 移除 modules 目录')"
        $removed += 'modules 目录'
    }

    if (Test-Path -LiteralPath $ToolsDir) {
        if (Remove-PathEntry -Entry $ToolsDir) {
            Write-Host "  $(col_a_success '✓ 已从用户 PATH 移除 tools 目录')"
            $removed += 'tools 目录'
        }
    }

    Show-Blank
    Write-Host "  $(col_a_line (sep))"
    if ($removed.Count -gt 0) {
        Write-Host "  $(col_a_success '✅ 移除成功！')"
        Write-Host "  $(col_a_text ('  已移除：' + ($removed -join '、')))"
        Show-Blank
        Write-Host "  $(col_a_text '请【重新打开终端】后生效。')"
        Write-Host "  $(col_a_text_muted "  工具文件仍保留在：$ToolDir")"
    } else {
        Write-Host "  $(col_a_text_muted '⚪ 无需移除（用户 PATH 中没有本工具的路径）')"
    }
    Wait-Key '按任意键返回菜单...'
}

# ------------------------------------------------------------
# 单键读取（ui.ps1 缺失时的降级方案）
# ------------------------------------------------------------
function Read-SingleKey {
    $k = [Console]::ReadKey($true)
    return $k.KeyChar.ToString().ToUpper()
}

# ------------------------------------------------------------
# 主循环
# ------------------------------------------------------------
while ($true) {

    Clear-Screen
    Write-Host ''
    Write-Host "  $(col_a_title 'TT_Media_Tools — 环境管理')"
    Write-Host "  $(col_a_line (sep))"
    Show-Blank
    Write-Host "  $(col_a_text_muted '工具目录：')$(col_a_text $ToolDir)"

    $ff = Get-FfprobeState
    switch ($ff.Source) {
        'path'    { $ffLine = "$(col_a_success '已找到')  $(col_a_text $ff.Detail)" }
        'pending' { $ffLine = "$(col_a_text_muted '在 tools\ 内，重开终端后生效')" }
        'tools'   { $ffLine = "$(col_a_success '在 tools\ 目录内')  $(col_a_text_muted '（尚未加入 PATH）')" }
        'tooldir' { $ffLine = "$(col_a_success '在工具目录内')" }
        default   { $ffLine = "$(col_a_warning '未找到（菜单 1 / 2 / 5 需要）')" }
    }
    Write-Host "  $(col_a_text_muted 'ffprobe ：')$ffLine"

    $fm = Get-FfmpegState
    switch ($fm.Source) {
        'path'    { $ffmLine = "$(col_a_success '已找到')  $(col_a_text $fm.Detail)" }
        'pending' { $ffmLine = "$(col_a_text_muted '在 tools\ 内，重开终端后生效')" }
        'tools'   { $ffmLine = "$(col_a_success '在 tools\ 目录内')  $(col_a_text_muted '（尚未加入 PATH）')" }
        'tooldir' { $ffmLine = "$(col_a_success '在工具目录内')" }
        default   { $ffmLine = "$(col_a_warning '未找到（菜单 6 需要）')" }
    }
    Write-Host "  $(col_a_text_muted 'ffmpeg  ：')$ffmLine"
    Show-Blank
    Write-Host "  $(col_a_line (sep))"

    if (-not $HasUi) {
        Show-Blank
        Write-Host "  $(col_a_text_muted '[1] 安装    [2] 移除    [3] 装 FFmpeg    [Q] 退出')"
        Write-Host ''
        Write-Host '  请按键（无需回车）：' -NoNewline
        $key = Read-SingleKey
        Write-Host $key
        switch ($key) {
            '1' { Invoke-Install; continue }
            '2' { Invoke-Uninstall; continue }
            '3' { Invoke-WingetInstall; continue }
            'Q' { return }
            default { continue }
        }
    }

    # 有 ui.ps1 时用竖向菜单
    Show-Blank
    $menuLabels = @(
        '[1] 安装 — 将本目录加入用户 PATH',
        '[2] 移除 — 从用户 PATH 中清除本目录',
        '[3] 用 winget 安装 FFmpeg（含 ffprobe）'
    )
    $pick = -1
    try {
        $pick = Arrow-Menu -Options $menuLabels -DefaultIndex 0 `
            -Footer1 "  $(col_a_text_muted '[↑↓]移动  [1-3]直达  [Enter]确认  [q/Esc]退出')"
    } catch [System.OperationCanceledException] {
        Write-Host ''
        Write-Host "  $(col_a_text_muted '已退出。')"
        return
    }

    switch ($pick) {
        0 { Invoke-Install }
        1 { Invoke-Uninstall }
        2 { Invoke-WingetInstall }
        default { continue }
    }
}