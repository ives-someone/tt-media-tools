<#
Copyright (c) 2026 IVES
本项目采用 GPL-3.0 开源协议，详见仓库根目录 LICENSE

============================================================
clean_temp.ps1 — 清理 TT 生成文件
============================================================
v1.0：清理本工具集生成的临时文件（当前文件夹，可选递归）：
      .embyignore、*.bak、TT 命名的 CSV / TXT。
v1.1：改为先选类型（.embyignore / *.bak / CSV / TXT 二级菜单）再扫描，
      一次只清理所选类型；不再把所有候选混在一起。
v1.2：名称由「临时文件」改为「生成文件」（.embyignore 不算临时文件）。

【清理范围】
    1、.embyignore（精确文件名）
    2、*.bak（任意文件名）
    3、CSV：nfo_export_*.csv、top_finder_全量数据集_*.csv
    4、TXT：nfo_pending_*.txt、nfo_map_*.txt、rename_map_*.txt、
       rename_backup_*.txt、time_clear_map_*.txt、list.txt、list_<时间>.txt、
       未找到同名视频文件的nfo列表.txt、本文件夹内文件筛选&排序统计_*.txt、
       孤立NFO列表_*.txt、不一致NFO列表_*.txt
       （CSV / TXT 只匹配以上 TT 文件名前缀，避免误删其他文件）

【删除方式】
    1、默认逐个文件预览并确认：[d]删除 / [s]保留 / [q]结束
    2、可选不预览直接全部删除（先显示风险提示，再确认）
    3、本地路径移入回收站（可从回收站恢复）；UNC/SMB 或网络驱动器上
       回收站不可用，会明确提示，确认后直接永久删除。

【维护约定】
    任何模块新增或改名「TT 生成的产物文件」（CSV / TXT / 其他临时文件）时，
    必须同步更新本文件顶部的匹配规则（CleanCsvPrefixes / CleanTxtPrefixes /
    CleanTxtExact / CleanListRegex），并同步 README「文件清单」下的维护约定；
    .embyignore 与 *.bak 不做前缀匹配，无需改。

【兼容性】PowerShell 5.1 / 7.x，未使用 PS7 专属语法。
#>

# ========== 加载公共 UI 框架 ==========
. (Join-Path $PSScriptRoot "ui\ui.ps1")

# ========== 配置：TT 生成文件的匹配规则 ==========
# 回收站 API（Microsoft.VisualBasic）：本地删除放进回收站
$script:RecycleApiReady = $false
try {
    Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction Stop
    $script:RecycleApiReady = $true
} catch { }

# ⚠ 维护约定：新增 / 改名 TT 产物文件时同步改这里（见文件头【维护约定】与 README）
$script:CleanCsvPrefixes = @('nfo_export_', 'top_finder_全量数据集_')
$script:CleanTxtPrefixes = @(
    'nfo_pending_', 'nfo_map_',
    'rename_map_', 'rename_backup_', 'time_clear_map_',
    '本文件夹内文件筛选&排序统计_', '孤立NFO列表_', '不一致NFO列表_'
)
$script:CleanTxtExact = @('list.txt', '未找到同名视频文件的nfo列表.txt')
$script:CleanListRegex = '^list_\d{8}_\d{6}(_\d+)?\.txt$'

# 判断文件名属于哪一类清理项（返回 kind 或 $null）
function Get-CleanMatchKind {
    param([string]$Name)

    if ($Name -ieq '.embyignore') { return 'embyignore' }
    if ($Name -like '*.bak') { return 'bak' }

    $ext = [System.IO.Path]::GetExtension($Name).ToLowerInvariant()
    if ($ext -eq '.csv') {
        foreach ($p in $script:CleanCsvPrefixes) {
            if ($Name.StartsWith($p, [System.StringComparison]::OrdinalIgnoreCase)) { return 'csv' }
        }
        return $null
    }
    if ($ext -eq '.txt') {
        foreach ($e in $script:CleanTxtExact) {
            if ($Name -ieq $e) { return 'txt' }
        }
        foreach ($p in $script:CleanTxtPrefixes) {
            if ($Name.StartsWith($p, [System.StringComparison]::OrdinalIgnoreCase)) { return 'txt' }
        }
        if ($Name -match $script:CleanListRegex) { return 'txt' }
        return $null
    }
    return $null
}

function Get-CleanKindLabel {
    param([string]$Kind)
    switch ($Kind) {
        'embyignore' { return '.embyignore' }
        'bak'        { return '*.bak' }
        'csv'        { return 'CSV' }
        default      { return 'TXT' }
    }
}

# 扫描候选文件：按类型排序（.embyignore → *.bak → CSV → TXT），组内按完整路径
function Get-CleanCandidates {
    param([string]$Root, [bool]$Recurse, [string]$KindFilter = '')

    $files = @()
    try {
        if ($Recurse) {
            $files = @(Get-ChildItem -LiteralPath $Root -File -Recurse -ErrorAction SilentlyContinue)
        } else {
            $files = @(Get-ChildItem -LiteralPath $Root -File -ErrorAction SilentlyContinue)
        }
    } catch {
        return @()
    }

    $out = New-Object System.Collections.Generic.List[object]
    foreach ($f in $files) {
        $kind = Get-CleanMatchKind -Name $f.Name
        if (-not $kind) { continue }
        if ($KindFilter -and $kind -ne $KindFilter) { continue }
        $out.Add([PSCustomObject]@{
            FullPath  = $f.FullName
            Name      = $f.Name
            Kind      = $kind
            KindLabel = (Get-CleanKindLabel -Kind $kind)
            Length    = $f.Length
            LastWrite = $f.LastWriteTime
        })
    }
    $sorted = @($out | Sort-Object -Property @{ Expression = {
        switch ($_.Kind) { 'embyignore' { 0 } 'bak' { 1 } 'csv' { 2 } default { 3 } }
    } }, FullPath)
    return $sorted
}

# 相对路径显示（递归时用）
function Get-CleanDisplayPath {
    param([string]$Root, [string]$FullPath)
    if ($FullPath.StartsWith($Root, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $FullPath.Substring($Root.Length).TrimStart('\')
    }
    return $FullPath
}

# 回收站是否可用：UNC 或网络驱动器不可用
function Test-RecycleAvailable {
    param([string]$Root)
    if ($Root.StartsWith('\\')) { return $false }
    try {
        $rootPath = [System.IO.Path]::GetPathRoot($Root)
        if ($rootPath -match '^[A-Za-z]:\\') {
            $di = New-Object System.IO.DriveInfo($rootPath)
            if ($di.DriveType -eq [System.IO.DriveType]::Network) { return $false }
        }
    } catch { }
    return $true
}

# 删除一个文件：本地走回收站，不可用时直接删
function Remove-CleanFile {
    param([string]$Path, [bool]$UseRecycle)
    if ($UseRecycle) {
        [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile(
            $Path,
            [Microsoft.VisualBasic.FileIO.UIOption]::OnlyErrorDialogs,
            [Microsoft.VisualBasic.FileIO.RecycleOption]::SendToRecycleBin)
    } else {
        [System.IO.File]::Delete($Path)
    }
}

# ========== 主循环 ==========
while ($true) {

    Clear-Screen
    Write-Host ""

    $root = $PWD.ProviderPath
    $cwdDisplay = $root
    if ($cwdDisplay.Length -gt 78) {
        $cwdDisplay = $cwdDisplay.Substring(0, 38) + '…' + $cwdDisplay.Substring($cwdDisplay.Length - 38)
    }

    $useRecycle = ((Test-RecycleAvailable -Root $root) -and $script:RecycleApiReady)

    Write-Host "  $(col_a_title 'clean_temp.ps1 — 清理 TT 生成文件')"
    Write-Host "  $(col_a_line (sep))"
    Write-Host ""
    Write-Host "  $(col_a_text_muted '处理文件夹：')$(col_a_text $cwdDisplay)"
    Write-Host ""
    Write-Host "  $(col_a_text_muted '清理本工具集生成的文件：.embyignore、*.bak、TT 命名的 CSV / TXT')"
    Write-Host "  $(col_a_text_muted 'CSV/TXT 只匹配 TT 文件名前缀（如 nfo_export_、nfo_map_、list_时间），不碰其他文件')"
    Write-Host "  $(col_a_text_muted '一次只清理一种类型：先选类型再扫描；要多清几类重复运行即可')"
    if ($useRecycle) {
        Write-Host "  $(col_a_text_muted '删除方式：本地路径移入回收站，可从回收站恢复')"
    } else {
        Write-Host "  $(col_a_warning '⚠  UNC/SMB 或网络驱动器：回收站不可用，删除将是永久删除（不可恢复）')"
    }
    Write-Host ""

    # ---- 扫描范围 ----
    Write-Host "  $(col_a_text '扫描范围：')"
    Write-Host "  $(col_a_line (sep_weak))"
    $scopeOpts = @(
        @{ Label = '[n]仅当前文件夹'; Value = 'flat' }
        @{ Label = '[y]递归子文件夹'; Value = 'recurse' }
        @{ Label = '[q/Esc]退出'; Value = 'exit' }
    )
    $scopePick = Select-Horizontal -Options $scopeOpts -Prompt '' -InitialIndex 0
    if ($null -eq $scopePick -or $scopePick -eq 'exit') { exit 0 }
    $doRecurse = ($scopePick -eq 'recurse')

    # ---- 清理类型（二级菜单）----
    Show-MenuTitle '清理类型'
    Write-Host "  $(col_a_text_muted '.embyignore：忽略文件 ｜ *.bak：备份文件')"
    Write-Host "  $(col_a_text_muted 'CSV：nfo_export_* / top_finder_全量数据集_*')"
    Write-Host "  $(col_a_text_muted 'TXT：nfo_pending_* / nfo_map_* / rename_map_* / list_时间 等')"
    Write-Host ""
    $typeOpts = @(
        @{ Label = '[1] .embyignore'; Value = 'embyignore' }
        @{ Label = '[2] *.bak'; Value = 'bak' }
        @{ Label = '[3] CSV'; Value = 'csv' }
        @{ Label = '[4] TXT'; Value = 'txt' }
        @{ Label = '[q/Esc] 返回'; Value = 'back' }
    )
    $typePick = Select-Horizontal -Options $typeOpts -Prompt '' -InitialIndex 0
    if ($null -eq $typePick -or $typePick -eq 'back' -or $typePick -eq 'exit') { continue }
    $kindLabel = Get-CleanKindLabel -Kind $typePick

    Write-Host ""
    Write-Host "  $(col_a_text_muted ('正在扫描 ' + $kindLabel + ' ...'))"
    $candidates = @(Get-CleanCandidates -Root $root -Recurse $doRecurse -KindFilter $typePick)

    if ($candidates.Count -eq 0) {
        Write-Host "  $(col_a_success ('✅  没有发现 ' + $kindLabel + ' 候选文件。'))"
        Write-Host ""
        Wait-AnyKey "  $(col_a_text_muted '按任意键返回开头...')"
        continue
    }

    $totalBytes = ($candidates | Measure-Object -Property Length -Sum).Sum

    Write-Host ""
    Write-Host "  $(col_a_title ('清理候选：' + $kindLabel + '（共 ' + $candidates.Count + ' 个）'))"
    Write-Host "  $(col_a_line (sep))"
    Write-Host "  $(col_a_text_muted ('合计 ' + [math]::Round($totalBytes / 1KB, 1) + ' KB'))"
    Write-Host ""

    $maxShow = 60
    $showN = [Math]::Min($maxShow, $candidates.Count)
    for ($i = 0; $i -lt $showN; $i++) {
        $c = $candidates[$i]
        $disp = Get-CleanDisplayPath -Root $root -FullPath $c.FullPath
        Write-Host ("  [{0}] {1}" -f $c.KindLabel, $disp)
    }
    if ($candidates.Count -gt $maxShow) {
        Write-Host "  $(col_a_text_muted ('  … 还有 ' + ($candidates.Count - $maxShow) + ' 个未显示'))"
    }
    Write-Host ""

    # ---- 清理方式 ----
    Show-MenuTitle '清理方式'
    $modeOpts = @(
        @{ Label = '[p] 逐个文件预览并确认（默认）'; Value = 'preview' }
        @{ Label = '[a] 不预览，直接全部删除'; Value = 'all' }
        @{ Label = '[q/Esc] 取消'; Value = 'cancel' }
    )
    $modePick = Select-Horizontal -Options $modeOpts -Prompt '' -InitialIndex 0
    if ($null -eq $modePick -or $modePick -eq 'cancel' -or $modePick -eq 'exit') { continue }

    $deleted = 0
    $kept = 0
    $failed = 0

    if ($modePick -eq 'all') {
        Write-Host ""
        Write-Host "  $(col_a_warning ('⚠  风险提示：将不再逐个确认，直接删除以上 ' + $candidates.Count + ' 个文件。'))"
        if ($useRecycle) {
            Write-Host "  $(col_a_text_muted '   本地路径：移入回收站，可从回收站恢复。')"
        } else {
            Write-Host "  $(col_a_warning '   UNC/SMB 或网络驱动器：回收站不可用，将直接永久删除（不可恢复）。')"
        }
        Write-Host ""
        $okOpts = @(
            @{ Label = '[y] 确认全部删除'; Value = 'yes' }
            @{ Label = '[n] 取消'; Value = 'no' }
        )
        $ok = Select-Horizontal -Options $okOpts -Prompt '' -InitialIndex 1
        if ($null -eq $ok -or $ok -ne 'yes') {
            Write-Host "  $(col_a_text_muted '已取消，未删除任何文件。')"
            Write-Host ""
            Wait-AnyKey "  $(col_a_text_muted '按任意键返回开头...')"
            continue
        }
        foreach ($c in $candidates) {
            try {
                Remove-CleanFile -Path $c.FullPath -UseRecycle $useRecycle
                $deleted++
            } catch {
                $failed++
                Write-Host "  $(col_a_error ('❌ 删除失败：' + $c.FullPath + ' — ' + $_.Exception.Message))"
            }
        }
    } else {
        for ($i = 0; $i -lt $candidates.Count; $i++) {
            $c = $candidates[$i]
            $disp = Get-CleanDisplayPath -Root $root -FullPath $c.FullPath
            Write-Host ""
            Write-Host "  $(col_a_text_muted ('[' + ($i + 1) + ' / ' + $candidates.Count + '] '))$(col_a_text ('[' + $c.KindLabel + '] ' + $disp))"
            Write-Host "  $(col_a_text_muted ('大小：' + [math]::Round($c.Length / 1KB, 1) + ' KB ｜ 修改时间：' + $c.LastWrite.ToString('yyyy-MM-dd HH:mm')))"
            $actOpts = @(
                @{ Label = '[d] 删除'; Value = 'del' }
                @{ Label = '[s] 保留'; Value = 'skip' }
                @{ Label = '[q/Esc] 结束'; Value = 'quit' }
            )
            $act = Select-Horizontal -Options $actOpts -Prompt '' -InitialIndex 1
            if ($null -eq $act -or $act -eq 'quit') {
                $kept += ($candidates.Count - $i)
                break
            }
            if ($act -eq 'skip') { $kept++; continue }
            try {
                Remove-CleanFile -Path $c.FullPath -UseRecycle $useRecycle
                $deleted++
                Write-Host "  $(col_a_success ('✅ 已删除：' + $disp))"
            } catch {
                $failed++
                Write-Host "  $(col_a_error ('❌ 删除失败：' + $disp + ' — ' + $_.Exception.Message))"
            }
        }
    }

    Write-Host ""
    Write-Host "  $(col_a_line (sep))"
    $summary = '完成：已删除 ' + $deleted + ' 个 ｜ 保留 ' + $kept + ' 个'
    if ($failed -gt 0) { $summary += ' ｜ 失败 ' + $failed + ' 个' }
    Write-Host "  $(col_a_success $summary)"
    Write-Host ""
    Wait-AnyKey "  $(col_a_text_muted '按任意键返回开头...')"
}