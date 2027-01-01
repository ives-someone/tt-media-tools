<#
Copyright (c) 2026 IVES
本项目采用 GPL-3.0 开源协议，详见仓库根目录 LICENSE

nfo_sync_clean.ps1
v5.0：在 nfo_title v4.0 基础上改为「Emby nfo 同步与孤立文件清理」：
    1. 主菜单拆成 [1] NFO 同步 / [2] 孤立文件清理；
    2. 孤立清理复用 time_clear 的口径，同时处理孤立 nfo 与孤立图片；
    3. 清理默认跳过，删除前生成 .bak，清理后可撤销。
v5.1：功能选择新增 [3] 播撒：把当前文件夹的指定文件（默认 .embyignore）复制到所有子文件夹，
     或生成固定模板 .embyignore（cover/thumb/poster 的 2~5）后播撒；执行前可选跳过文件夹
     （默认 P / 图片 / 短视频，可自定义多个关键词或不跳过，整棵子树跳过）；
     遇到已存在的同名文件时本次只询问一次。
v4.0：全面重写，对齐整套工具的 UI 规范与 nfo 写入安全规范。

【本版保留的原有行为】
    1. 只处理「视频文件 + 同名 .nfo」配对，不处理 -poster/-fanart 等附属 nfo
    2. 只改写已存在的 <title> / <sorttitle>，不新增标签（与旧版一致）
    3. 两种模式：y 仅修内外不一致 / s 仅导出日志
    4. 改写前生成 .bak，完成后可 u 撤销

【本版修正的问题】
    1. 编码：旧版无条件 ReadAllText/WriteAllText(UTF8)，GBK / UTF-16 的 nfo 会被整份写坏。
       改为字节读取 + BOM/严格UTF-8/GB18030 探测，并按原编码回写。
    2. XML 转义：旧版直接拼接标题，文件名含 & < > 时写出非法 XML；
       含 $ 时会被 -replace 当成分组引用吞掉。改为 SecurityElement::Escape + $ 转义。
    3. 标签正则：旧版 <title>.*</title> 为贪婪匹配，同一行有多个标签时会跨标签吞内容；
       改为 <title\b[^>]*>.*?</title> 惰性 + 允许标签带属性。
    4. 孤立 nfo 判定：旧版仅排除带连字符的 -poster 等，
       movie.nfo / tvshow.nfo / poster.nfo 会被误判为孤立文件并删除。
       改为复用 time_add/time_clear 的词干白名单 Test-ArtBaseName。
    5. 孤立清理默认值：旧版「回车/Y = 删除」，误触即删；改为默认 [s]跳过。
    6. 交互：Get-SingleKey 逐键 → Select-Horizontal 横向菜单；cls → Clear-Screen；
       裸 -ForegroundColor → col_a_* 配色体系。
    7. 撤销：旧版用 ReadAllText/WriteAllText 还原，GBK 备份会被转码；
       改为字节级 Copy-Item。

【兼容性】PowerShell 5.1 / 7.x 均可运行，未使用 PS7 专属语法。
#>

# ========== 加载公共 UI 框架 ==========
. (Join-Path $PSScriptRoot "ui\ui.ps1")
. (Join-Path $PSScriptRoot "common\common.ps1")

# ========== 配置 ==========
# 视频/附属文件扩展名已移至 common.ps1

# 附属文件白名单与 Test-ArtBaseName 已移至 common.ps1

# Show-MenuTitle 已移至 ui.ps1

# 长路径：必要时加 \\?\ 前缀（本地 C:\...；UNC \\server\share\... -> \\?\UNC\server\share\...）
# 用于 .nfo.bak 这类“原路径 + 4 字符”后可能超过 260 的情况
function ConvertTo-LongPath {
    param([string]$Path)
    if ([string]::IsNullOrEmpty($Path)) { return $Path }
    if ($Path -match '^\\\\\?\\') { return $Path }
    if ($Path -match '^\\\\') { return '\\?\UNC\' + $Path.Substring(2) }
    if ($Path -match '^[A-Za-z]:\\') { return '\\?\' + $Path }
    return $Path
}

# ========== 扫描范围与分组（默认仅当前目录；递归时按目录分组，孤立判定不跨目录） ==========
function Get-ScopeFiles {
    param([bool]$Recurse)
    if ($Recurse) {
        return @(Get-ChildItem -File -Recurse -ErrorAction SilentlyContinue)
    }
    return @(Get-ChildItem -File -ErrorAction SilentlyContinue)
}

function Get-FilesByDirectory {
    param($Files)
    $groups = @{}
    foreach ($f in @($Files)) {
        $dir = $f.DirectoryName
        if (-not $groups.ContainsKey($dir)) { $groups[$dir] = New-Object System.Collections.Generic.List[object] }
        $groups[$dir].Add($f) | Out-Null
    }
    return $groups
}

# 生成待确认清单 txt（UTF-8 带 BOM；不同文件之间空行隔开）
function Save-PendingList {
    param([string[]]$Lines, [string]$Title, [string[]]$ExtraHead = @())
    $ts = Get-Date -Format 'yyyyMMdd_HHmmss'
    $txtPath = Join-Path $PWD.ProviderPath ("nfo_pending_${ts}.txt")
    $head = @(
        "# $Title"
        "# 生成时间：$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
        "# 处理文件夹：$($PWD.ProviderPath)"
    ) + @($ExtraHead) + @("")
    $content = (($head + $Lines) -join "`r`n")
    [System.IO.File]::WriteAllText($txtPath, $content + "`r`n", (New-Object System.Text.UTF8Encoding($true)))
    return $txtPath
}

# 构建 NFO 同步待确认清单：按文件夹分组，只列内外不一致 / 编码异常的配对
function New-NfoPendingList {
    param([object[]]$WorkItems)
    $byDir = @{}
    foreach ($wi in $WorkItems) {
        if (-not $byDir.ContainsKey($wi.Dir)) { $byDir[$wi.Dir] = @() }
        $byDir[$wi.Dir] += $wi
    }

    # 先收集每个文件夹的“需处理”配对
    $groups = @()
    foreach ($dir in ($byDir.Keys | Sort-Object)) {
        $items = @($byDir[$dir] | Where-Object {
            $bad = (-not $_.Readable) -or ($null -eq $_.OldTitle)
            $diff = ($null -ne $_.OldTitle) -and ($_.OldTitle.Trim() -ne $_.NewBaseName.Trim())
            $bad -or $diff
        })
        if ($items.Count -gt 0) {
            $groups += [PSCustomObject]@{ Dir = $dir; Items = $items }
        }
    }

    # 按“需处理 nfo 数量”降序：问题最多的文件夹排组1（同数量按文件夹名升序，保证稳定）
    $groups = @($groups | Sort-Object -Property @{ Expression = { $_.Items.Count }; Descending = $true }, @{ Expression = { $_.Dir }; Ascending = $true })

    $groupsOut = @()
    $groupNo = 0
    $needPairs = 0
    foreach ($g in $groups) {
        $groupNo++
        $needPairs += $g.Items.Count
        $gl = @()
        $gl += "组$groupNo"
        $gl += (PadTo "序号" 5) + (PadTo "视频文件" 34) + "当前title"
        $i = 0
        foreach ($wi in ($g.Items | Sort-Object VideoName)) {
            $i++
            $cur = if ($null -eq $wi.OldTitle) { "[无标签]" } else { $wi.OldTitle }
            if (-not $wi.Readable) { $cur = "[编码无法识别]" }
            $gl += (PadTo ("{0,-3}" -f $i) 5) + (Format-Cell $wi.VideoName 34) + (Format-Cell $cur 26)
        }
        $groupsOut += [PSCustomObject]@{ Lines = $gl }
    }
    $allLines = @()
    foreach ($g in $groupsOut) { $allLines += $g.Lines; $allLines += "" }
    return [PSCustomObject]@{ Lines = $allLines; GroupCount = $groupNo; Groups = $groupsOut; NeedPairCount = $needPairs }
}

# 打印“需修改列表”：前 5 组 + 统计行；超过 5 组时生成 txt 并提示（不阻塞流程）
function Show-NfoPendingList {
    param([object[]]$WorkItems, [bool]$IsRecurse)
    $pending = New-NfoPendingList -WorkItems $WorkItems
    $pairTotal = $WorkItems.Count
    $dirTotal = @($WorkItems | Group-Object Dir).Count

    Write-Host ""
    Write-Host "  $(col_a_title '需修改列表')"
    Write-Host "  $(col_a_line (sep_weak))"
    Write-Host ""

    if ($pending.GroupCount -eq 0) {
        Write-Host "  $(col_a_success '✅  本次没有需要处理的配对（全部内外一致）。')"
        Write-Host ""
        return 0
    }

    $showCount = [Math]::Min(5, $pending.GroupCount)
    for ($gi = 0; $gi -lt $showCount; $gi++) {
        foreach ($line in $pending.Groups[$gi].Lines) { Write-Host "  $line" }
        Write-Host ""
    }

    $statLine = "共 $pairTotal 组配对（$dirTotal 组文件夹），其中 $($pending.NeedPairCount) 组需处理（$($pending.GroupCount) 组文件夹）"
    Write-Host "  $(col_a_text_muted $statLine)"
    Write-Host ""

    if ($pending.GroupCount -gt $showCount) {
        $modeText = if ($IsRecurse) { '模式：递归子文件夹（不递归的直接终端窗口里预览了，不会出现在这里）' } else { '模式：仅当前文件夹' }
        $headStat = "# $statLine"
        $txtPath = Save-PendingList -Lines $pending.Lines -Title $modeText -ExtraHead @($headStat)
        $txtName = [System.IO.Path]::GetFileName($txtPath)
        Write-Host "  $(col_a_warning "nfo 不一致的视频文件夹数量超过 5 组，请打开当前路径下生成的 $txtName 查看完整列表")"
        Write-Host ""
    }
    return $pending.NeedPairCount
}

# 提示查看清单并确认：y 继续 / n 取消（默认取消，删除/改写类安全优先）
function Confirm-PendingList {
    param([string]$TxtPath, [string]$Hint)
    Write-Host ""
    Write-Host "  $(col_a_success '✅  已生成待确认清单：')"
    Write-Host "    $(col_a_text $TxtPath)"
    Write-Host "  $(col_a_text_muted $Hint)"
    Write-Host "  $(col_a_text_muted '请先打开清单核对，确认无误后再继续。')"
    $opts = @(
        @{ Label = '[y]已确认，继续'; Value = 'yes' }
        @{ Label = '[n]取消'; Value = 'no' }
    )
    $pick = Select-Horizontal -Options $opts -Prompt '' -InitialIndex 1
    return ($pick -eq 'yes')
}

# ========== 孤立文件清理（按目录分组：nfo + 图片） ==========
function Get-OrphanGroups {
    param([hashtable]$Groups)
    $imageExts = @('.jpg', '.jpeg', '.png', '.webp')
    $result = @()
    $dirs = @($Groups.Keys | Sort-Object)
    $dirIdx = 0
    foreach ($dir in $dirs) {
        if ($dirs.Count -gt 1) {
            $dirIdx++
            Write-Host -NoNewline ("`r  " + (col_a_text_muted "判定孤立文件 [文件夹 $dirIdx/$($dirs.Count)]  $([System.IO.Path]::GetFileName($dir))") + "  ")
        }
        $files = $Groups[$dir]
        $videoBases = @($files | Where-Object {
            $videoExts -contains $_.Extension.TrimStart('.').ToLower()
        } | ForEach-Object { $_.BaseName })

        $orphanNfos = @($files | Where-Object {
            $_.Extension.ToLower() -eq '.nfo' -and
            -not (Test-ArtBaseNameLinkedToVideo -BaseName $_.BaseName -VideoBases $videoBases)
        })
        $orphanImgs = @($files | Where-Object {
            $imageExts -contains $_.Extension.ToLower() -and
            -not (Test-ArtBaseNameLinkedToVideo -BaseName $_.BaseName -VideoBases $videoBases)
        })

        if ($orphanNfos.Count -gt 0 -or $orphanImgs.Count -gt 0) {
            $result += [PSCustomObject]@{ Dir = $dir; OrphanNfos = $orphanNfos; OrphanImgs = $orphanImgs }
        }
    }
    if ($dirs.Count -gt 1) { Write-Host "" }
    return $result
}

# ========== nfo 同步：按目录配对（视频 + 同名 nfo） ==========
function Get-NfoWorkItems {
    param([hashtable]$Groups)
    $items = @()
    $dirs = @($Groups.Keys | Sort-Object)
    $multiDir = ($dirs.Count -gt 1)
    $printed = $false
    $dirIdx = 0
    foreach ($dir in $dirs) {
        $dirIdx++
        $files = $Groups[$dir]
        $videoList = @($files | Where-Object { $videoExts -contains $_.Extension.TrimStart('.').ToLower() })
        # 每个目录都先报一次文件夹进度，保证最后一个目录（哪怕没有视频）也能走到 n/n
        if ($multiDir) {
            Write-Host -NoNewline ("`r  " + (col_a_text_muted "读取 nfo [文件夹 $dirIdx/$($dirs.Count)] ...") + "  ")
            $printed = $true
        }
        $vidIdx = 0
        foreach ($vid in $videoList) {
            $vidIdx++
            if ($multiDir) {
                Write-Host -NoNewline ("`r  " + (col_a_text_muted "读取 nfo [文件夹 $dirIdx/$($dirs.Count)] 视频 $vidIdx/$($videoList.Count)：$(Format-TruncatedName -name $vid.Name -maxWidth 40)") + "  ")
            } elseif ($videoList.Count -gt 1) {
                Write-Host -NoNewline ("`r  " + (col_a_text_muted "读取 nfo 视频 $vidIdx/$($videoList.Count)：$(Format-TruncatedName -name $vid.Name -maxWidth 40)") + "  ")
                $printed = $true
            }
            $vidBase = $vid.BaseName
            if (Test-ArtBaseName -BaseName $vidBase) { continue }

            $nfoPath = Join-Path $dir "$vidBase.nfo"
            if (-not (Test-Path -LiteralPath $nfoPath)) { continue }

            $nfoObj = Get-Item -LiteralPath $nfoPath
            $oldTitle = $null; $oldSort = $null; $readOk = $true
            try {
                $bytes = [System.IO.File]::ReadAllBytes($nfoObj.FullName)
                $enc = Get-NfoEncoding -Bytes $bytes
                if ($null -eq $enc) {
                    $readOk = $false
                } else {
                    $rawText = $enc.GetString($bytes)
                    if ($rawText -match '<title\b[^>]*>(.*?)</title>') { $oldTitle = [System.Net.WebUtility]::HtmlDecode($matches[1]) }
                    if ($rawText -match '<sorttitle\b[^>]*>(.*?)</sorttitle>') { $oldSort = [System.Net.WebUtility]::HtmlDecode($matches[1]) }
                }
            } catch { $readOk = $false }

            $items += [PSCustomObject]@{
                VideoName    = $vid.Name
                NfoFile      = $nfoObj.Name
                NfoFullPath  = $nfoObj.FullName
                NewBaseName  = $vidBase
                OldTitle     = $oldTitle
                OldSortTitle = $oldSort
                Readable     = $readOk
                Dir          = $dir
            }
        }
    }
    if ($printed) { Write-Host "" }
    return $items
}

# ========== 孤立文件清理主流程 ==========
function Invoke-OrphanCleanup {
    param([hashtable]$Groups, [bool]$ShowListTxt)

    # 误选防护：当前文件夹没有任何视频时，孤立判定会把所有 nfo/图片都当无主文件
    $videoCount = 0
    foreach ($files in $Groups.Values) {
        foreach ($f in $files) {
            if ($videoExts -contains $f.Extension.TrimStart('.').ToLower()) { $videoCount++ }
        }
    }
    if ($videoCount -eq 0) {
        Write-Host ""
        Write-Host "  $(col_a_warning '⚠  本文件夹内没有视频文件。')"
        Write-Host "  $(col_a_warning '   孤立清理会把这里所有 nfo / 图片都视为无主文件，可能误删图包或素材。')"
        $guardOpts = @(
            @{ Label = '[n]取消（推荐）'; Value = 'no' }
            @{ Label = '[y]确认继续清理'; Value = 'yes' }
        )
        $guard = Select-Horizontal -Options $guardOpts -Prompt '' -InitialIndex 0
        if ($null -eq $guard -or $guard -ne 'yes') {
            Write-Host "  $(col_a_text_muted '已取消孤立清理。')"
            return
        }
    }

    $orphanGroups = @(Get-OrphanGroups -Groups $Groups)
    $orphanNfos = @($orphanGroups | ForEach-Object { $_.OrphanNfos })
    $orphanImgs = @($orphanGroups | ForEach-Object { $_.OrphanImgs })

    $total = $orphanNfos.Count + $orphanImgs.Count
    if ($total -eq 0) {
        Write-Host "  $(col_a_success '✅  未发现孤立 nfo 或图片。')"
        return
    }

    # 递归模式：先落盘清单并等确认，确认后才进入原有清理流程
    if ($ShowListTxt) {
        $listLines = @()
        foreach ($g in $orphanGroups) {
            $listLines += "[$($g.Dir)]"
            foreach ($o in $g.OrphanNfos) {
                $listLines += "  NFO ：$($o.FullName)"
                $listLines += ""
            }
            foreach ($o in $g.OrphanImgs) {
                $listLines += "  图片：$($o.FullName)"
                $listLines += ""
            }
            $listLines += ""
        }
        $txtPath = Save-PendingList -Lines $listLines -Title '孤立文件清理待确认清单（递归扫描）'
        if (-not (Confirm-PendingList -TxtPath $txtPath -Hint '清单内为本脚本判定为孤立的 nfo / 图片；清理后会生成 .bak，可撤销。')) {
            return
        }
    }

    $deleted = @()

    if ($orphanNfos.Count -gt 0) {
        Write-Host "  $(col_a_warning "⚠  发现 $($orphanNfos.Count) 个孤立 nfo（无同名视频）：")"
        foreach ($o in $orphanNfos) { Write-Host "  📄 $($o.FullName)" }
        Write-Host ""
        Write-Host "  $(col_a_text ('孤立 nfo 清理：'))"
        Write-Host "  $(col_a_line (sep_weak))"

        $opts = @(
            @{ Label = '[d]删除并备份'; Value = 'clean' }
            @{ Label = '[s]跳过'; Value = 'skip' }
            @{ Label = '[q/Esc]返回'; Value = 'back' }
        )
        $pick = Select-Horizontal -Options $opts -Prompt '' -InitialIndex 1
        if ($null -eq $pick -or $pick -eq 'back') { return }

        if ($pick -eq 'clean') {
            foreach ($o in $orphanNfos) {
                try {
                    $bak = $o.FullName + '.bak'
                    [System.IO.File]::Copy($o.FullName, $bak, $true)
                    [System.IO.File]::Delete($o.FullName)
                    $deleted += [PSCustomObject]@{ FilePath = $o.FullName; BakPath = $bak }
                    Write-Host "  $(col_a_success "🗑 $($o.FullName) | 已删除（备份：$bak）")"
                } catch {
                    Write-Host "  $(col_a_error "❌ $($o.FullName) | 清理失败：$_")"
                }
            }
        }
    }

    if ($orphanImgs.Count -gt 0) {
        Write-Host ""
        Write-Host "  $(col_a_warning "⚠  发现 $($orphanImgs.Count) 个孤立图片（无同名视频）：")"
        foreach ($o in $orphanImgs) { Write-Host "  🖼  $($o.FullName)" }
        Write-Host ""
        Write-Host "  $(col_a_text ('孤立图片清理：'))"
        Write-Host "  $(col_a_line (sep_weak))"

        $opts = @(
            @{ Label = '[d]删除并备份'; Value = 'clean' }
            @{ Label = '[s]跳过'; Value = 'skip' }
            @{ Label = '[q/Esc]返回'; Value = 'back' }
        )
        $pick = Select-Horizontal -Options $opts -Prompt '' -InitialIndex 1
        if ($null -eq $pick -or $pick -eq 'back') { return }

        if ($pick -eq 'clean') {
            foreach ($o in $orphanImgs) {
                try {
                    $bak = $o.FullName + '.bak'
                    [System.IO.File]::Copy($o.FullName, $bak, $true)
                    [System.IO.File]::Delete($o.FullName)
                    $deleted += [PSCustomObject]@{ FilePath = $o.FullName; BakPath = $bak }
                    Write-Host "  $(col_a_success "🗑 $($o.FullName) | 已删除（备份：$bak）")"
                } catch {
                    Write-Host "  $(col_a_error "❌ $($o.FullName) | 清理失败：$_")"
                }
            }
        }
    }

    if ($deleted.Count -gt 0) {
        Write-Host ""
        Write-Host "  $(col_a_text ('清理完成，可撤销：'))"
        $undoOpts = @(
            @{ Label = '[u]撤销本次删除'; Value = 'undo' }
            @{ Label = '[q/Esc]保留删除结果'; Value = 'keep' }
        )
        $undo = Select-Horizontal -Options $undoOpts -Prompt '' -InitialIndex 0 -RequireExplicit
        if ($undo -eq 'undo') {
            $ok = 0
            foreach ($d in $deleted) {
                try {
                    [System.IO.File]::Copy($d.BakPath, $d.FilePath, $true)
                    Remove-Item -LiteralPath $d.BakPath -Force -ErrorAction SilentlyContinue
                    Write-Host "  $(col_a_success "↩ $($d.FilePath) | 已还原")"
                    $ok++
                } catch {
                    Write-Host "  $(col_a_error "❌ $($d.FilePath) | 还原失败：$_")"
                }
            }
            Write-Host "  $(col_a_success "✅  已还原 $ok 个文件")"
        }
    }
}

# ========== 表格格式化 ==========
$script:W1 = 4    # 序号
$script:W2 = 34   # 视频文件 / nfo 文件
$script:W3 = 26   # 当前 title
$script:W4 = 26   # 目标值
$tableSep = sep_weak -Len ($script:W1 + $script:W2 + $script:W3 + $script:W4 + 16)

# Get-DisplayWidth 已移至 ui.ps1

# PadTo 已移至 ui.ps1

function Format-TruncatedName {
    param([string]$name, [int]$maxWidth = 30)
    if (-not $name) { return "" }
    $base = [System.IO.Path]::GetFileNameWithoutExtension($name)
    $ext  = [System.IO.Path]::GetExtension($name)
    if ((Get-DisplayWidth $name) -le $maxWidth) { return $name }
    $budget = $maxWidth - (Get-DisplayWidth $ext) - (Get-DisplayWidth "…")
    if ($budget -lt 4) { $budget = 4 }
    $res = ""; $curW = 0
    foreach ($c in $base.ToCharArray()) {
        $cw = if ($c -gt 0x2E7F -or ($c -ge 0xFF00 -and $c -le 0xFFEF)) { 2 } else { 1 }
        if ($curW + $cw -gt $budget) { break }
        $res += $c; $curW += $cw
    }
    return $res + "…" + $ext
}

# 单元格：截断 + 按视觉宽度补齐
function Format-Cell {
    param([string]$Text, [int]$Width, [int]$TruncTo = 0)
    if ($TruncTo -le 0) { $TruncTo = $Width - 2 }
    if ($TruncTo -lt 4) { $TruncTo = 4 }
    return (PadTo (Format-TruncatedName -name $Text -maxWidth $TruncTo) $Width)
}

function Show-TableHeader {
    param([string]$H2, [string]$H3, [string]$H4)
    $hdr = (PadTo "序号" $script:W1) + (PadTo $H2 $script:W2) + (PadTo $H3 $script:W3) + (PadTo $H4 $script:W4) + "状态"
    Write-Host ("  " + $hdr)
    Write-Host "  $(col_a_line $tableSep)"
}

# nfo 编码探测已移至 common.ps1（Get-NfoEncoding）

# ========== 播撒文件（Emby 新版：子文件夹自带忽略规则） ==========
# 把当前文件夹（根）里选定的文件（默认 .embyignore）复制到所有子文件夹；
# 也可先生成固定模板 .embyignore 再播撒。
# 名字为 P / 图片 / 短视频 的文件夹整棵子树跳过（不进、不复制）。
$script:ScatterSkipDirs = @('P', '图片', '短视频')
$script:ScatterTemplateLines = @(
    'cover2.*', 'cover3.*', 'cover4.*', 'cover5.*',
    'thumb2.*', 'thumb3.*', 'thumb4.*', 'thumb5.*',
    'poster2.*', 'poster3.*', 'poster4.*', 'poster5.*'
)

# 递归收集需要播撒的子文件夹（广度优先；跳过排除名字与重解析点）
function Get-ScatterTargetDirs {
    param([string]$Root, [string[]]$SkipDirs = @())

    $targets = New-Object System.Collections.Generic.List[string]
    $queue = New-Object System.Collections.Generic.Queue[string]
    $queue.Enqueue($Root)
    while ($queue.Count -gt 0) {
        $cur = $queue.Dequeue()
        $subDirs = @()
        try { $subDirs = @(Get-ChildItem -LiteralPath $cur -Directory -ErrorAction Stop) } catch { continue }
        foreach ($d in $subDirs) {
            if ($SkipDirs -contains $d.Name) { continue }
            if ($d.Attributes -band [System.IO.FileAttributes]::ReparsePoint) { continue }
            $targets.Add($d.FullName)
            $queue.Enqueue($d.FullName)
        }
    }
    return $targets
}

function Invoke-EmbyIgnoreScatter {
    param([string]$Root)

    $fileName = ''
    $srcPath  = ''

    Clear-Screen
    Write-Host ""
    Write-Host "  $(col_a_title '播撒 — 把文件复制到所有子文件夹')"
    Write-Host "  $(col_a_line (sep))"
    Write-Host ""
    $cwdDisplay = $Root
    if ($cwdDisplay.Length -gt 78) {
        $cwdDisplay = $cwdDisplay.Substring(0, 38) + '…' + $cwdDisplay.Substring($cwdDisplay.Length - 38)
    }
    Write-Host "  $(col_a_text_muted '处理文件夹：')$(col_a_text $cwdDisplay)"
    Write-Host ""
    Write-Host "  $(col_a_text_muted '把当前文件夹的指定文件复制到所有子文件夹（递归）；已有同名文件时本次只询问一次')"
    Write-Host "  $(col_a_text_muted '跳过文件夹：默认 P / 图片 / 短视频，可在下一步改为自定义或不跳过')"
    Write-Host ""

    # ---- 选择方式 ----
    Show-MenuTitle '选择方式'
    $modeOpts = @(
        @{ Label = '[f] 选已有文件（.embyignore 或自定义）'; Value = 'file' }
        @{ Label = '[g] 生成固定模板 .embyignore 并播撒'; Value = 'template' }
        @{ Label = '[q/Esc] 返回'; Value = 'exit' }
    )
    $modePick = Select-Horizontal -Options $modeOpts -Prompt '' -InitialIndex 0
    if ($null -eq $modePick -or $modePick -eq 'exit') { return }

    if ($modePick -eq 'template') {
        Write-Host ""
        Write-Host "  $(col_a_text '为什么要生成这个：')"
        Write-Host "  $(col_a_text_muted 'Emby 新版本不再自动隐藏 cover2 / thumb2 / poster2 这类变体图片，')"
        Write-Host "  $(col_a_text_muted '它们会直接显示在文件夹界面；需要在每个文件夹放 .embyignore 声明这些模式。')"
        Write-Host "  $(col_a_text_muted '本功能在当前文件夹生成固定模板（cover/thumb/poster 的 2~5），再播撒到所有子文件夹。')"
        Write-Host ""
        Write-Host "  $(col_a_text_muted '模板内容（12 行）：')"
        foreach ($l in $script:ScatterTemplateLines) { Write-Host "    $(col_a_text $l)" }
        Write-Host ""

        $fileName = '.embyignore'
        $srcPath = Join-Path $Root $fileName

        if ([System.IO.File]::Exists((ConvertTo-LongPath $srcPath))) {
            Write-Host "  $(col_a_warning ('⚠  当前文件夹已有 ' + $fileName + '，生成会先备份为 ' + $fileName + '.bak 再覆盖'))"
            $ovOpts = @(
                @{ Label = '[y] 覆盖（旧文件备份 .bak）'; Value = 'yes' }
                @{ Label = '[n] 取消（保持不变）'; Value = 'no' }
            )
            $ovPick = Select-Horizontal -Options $ovOpts -Prompt '' -InitialIndex 1
            if ($null -eq $ovPick -or $ovPick -ne 'yes') {
                Write-Host "  $(col_a_text_muted '已取消。')"
                return
            }
            try {
                [System.IO.File]::Copy((ConvertTo-LongPath $srcPath), (ConvertTo-LongPath ($srcPath + '.bak')), $true)
            } catch {
                Write-Host "  $(col_a_error ('❌ 备份旧 ' + $fileName + ' 失败：' + $_.Exception.Message))"
                return
            }
        }

        try {
            $content = (($script:ScatterTemplateLines -join "`r`n") + "`r`n")
            [System.IO.File]::WriteAllText($srcPath, $content, (New-Object System.Text.UTF8Encoding($false)))
        } catch {
            Write-Host "  $(col_a_error ('❌ 写入 ' + $fileName + ' 失败：' + $_.Exception.Message))"
            return
        }
        Write-Host "  $(col_a_success ('✅ 已生成固定模板：' + $fileName))"
        Write-Host ""
    } else {
        $raw = Read-Host "  请输入要播撒的文件名（当前文件夹内，回车默认 .embyignore）"
        if ([string]::IsNullOrWhiteSpace($raw)) { $raw = '.embyignore' }
        $fileName = $raw.Trim().Trim('"')
        $srcPath = Join-Path $Root $fileName
        if (-not [System.IO.File]::Exists((ConvertTo-LongPath $srcPath))) {
            Write-Host "  $(col_a_error ('❌ 当前文件夹没有 ' + $fileName))"
            Write-Host ""
            Wait-AnyKey "  按任意键返回..."
            return
        }
        try {
            $lineCount = @(Get-Content -LiteralPath $srcPath -ErrorAction Stop).Count
            Write-Host "  $(col_a_text_muted '源文件：')$(col_a_success $fileName)$(col_a_text_muted ('（' + $lineCount + ' 行）'))"
        } catch {
            Write-Host "  $(col_a_error ('❌ 无法读取 ' + $fileName + '：' + $_.Exception.Message))"
            Write-Host ""
            Wait-AnyKey "  按任意键返回..."
            return
        }
        Write-Host ""
    }

    # ---- 跳过文件夹（可选；默认 P / 图片 / 短视频） ----
    $defaultSkip = @($script:ScatterSkipDirs)
    Show-MenuTitle '跳过文件夹'
    Write-Host "  $(col_a_text_muted ('默认跳过：' + ($defaultSkip -join ' / ') + '（整棵子树不进、不复制）'))"
    Write-Host "  $(col_a_text_muted '可改为自定义多个关键词，或不跳过任何文件夹')"
    Write-Host ""
    $skipOpts = @(
        @{ Label = ('[d] 默认（' + ($defaultSkip -join '/') + '）'); Value = 'default' }
        @{ Label = '[c] 自定义关键词'; Value = 'custom' }
        @{ Label = '[n] 不跳过'; Value = 'none' }
        @{ Label = '[q/Esc] 返回'; Value = 'exit' }
    )
    $skipPick = Select-Horizontal -Options $skipOpts -Prompt '' -InitialIndex 0
    if ($null -eq $skipPick -or $skipPick -eq 'exit') { return }

    if ($skipPick -eq 'default') {
        $skipDirs = $defaultSkip
    } elseif ($skipPick -eq 'none') {
        $skipDirs = @()
    } else {
        $rawSkip = Read-Host ('  请输入要跳过的文件夹名（多个用逗号或空格分隔，回车默认：' + ($defaultSkip -join ',') + '）')
        if ([string]::IsNullOrWhiteSpace($rawSkip)) {
            $skipDirs = $defaultSkip
        } else {
            $skipDirs = @($rawSkip -split '[,\s，、;；]+' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | ForEach-Object { $_.Trim() } | Select-Object -Unique)
        }
    }
    $skipText = if ($skipDirs.Count -gt 0) { $skipDirs -join ' / ' } else { '（不跳过）' }
    Write-Host "  $(col_a_text_muted '跳过文件夹：')$(col_a_text $skipText)"
    Write-Host ""

    # ---- 扫描子文件夹 ----
    Write-Host "  $(col_a_text_muted '正在扫描子文件夹...')"
    $targets = @(Get-ScatterTargetDirs -Root $Root -SkipDirs $skipDirs)
    if ($targets.Count -eq 0) {
        Write-Host "  $(col_a_warning '⚠  当前文件夹下没有需要处理的子文件夹。')"
        Write-Host ""
        Wait-AnyKey "  按任意键返回..."
        return
    }

    $existing = @()
    $newOnes = @()
    foreach ($dir in $targets) {
        $dst = Join-Path $dir $fileName
        if ([System.IO.File]::Exists((ConvertTo-LongPath $dst))) { $existing += $dir } else { $newOnes += $dir }
    }

    Write-Host "  $(col_a_text_muted ('子文件夹共 ' + $targets.Count + ' 个：缺 ' + $fileName + ' ' + $newOnes.Count + ' 个，已有 ' + $existing.Count + ' 个'))"
    Write-Host ""

    # 已有文件：本次操作只问一次，后续统一按该决定处理（直到下次运行本功能）
    $overwrite = $false
    if ($existing.Count -gt 0) {
        Show-MenuTitle ('已有 ' + $fileName)
        Write-Host "  $(col_a_text_muted ('有 ' + $existing.Count + ' 个子文件夹已存在 ' + $fileName + '，本次操作只询问一次：'))"
        Write-Host ""
        $ovOpts = @(
            @{ Label = ('[y]全部覆盖（' + $existing.Count + ' 个）'); Value = 'overwrite' }
            @{ Label = '[n]全部跳过'; Value = 'skip' }
        )
        $ovPick = Select-Horizontal -Options $ovOpts -Prompt '' -InitialIndex 1
        if ($null -eq $ovPick) { return }
        $overwrite = ($ovPick -eq 'overwrite')
    }

    $toCopy = @($newOnes)
    if ($overwrite) { $toCopy += $existing }
    $skipCount = if ($overwrite) { 0 } else { $existing.Count }

    Write-Host ""
    Write-Host "  $(col_a_title '播撒计划')"
    Write-Host "  $(col_a_line (sep))"
    Write-Host "  $(col_a_text_muted '播撒文件：')$(col_a_text $fileName)"
    Write-Host "  $(col_a_text_muted '跳过文件夹：')$(col_a_text $skipText)"
    Write-Host "  $(col_a_text_muted '新复制：')$(col_a_text $newOnes.Count)$(col_a_text_muted ' 个 ｜ 覆盖：')$(col_a_text $(if ($overwrite) { $existing.Count } else { 0 }))$(col_a_text_muted ' 个 ｜ 跳过：')$(col_a_text $skipCount)$(col_a_text_muted ' 个')"
    Write-Host ""

    if ($toCopy.Count -eq 0) {
        Write-Host "  $(col_a_text_muted '没有需要复制的子文件夹。')"
        Write-Host ""
        Wait-AnyKey "  按任意键返回..."
        return
    }

    Show-MenuTitle '确认执行'
    $confirmOpts = @(
        @{ Label = '[y]开始播撒'; Value = 'yes' }
        @{ Label = '[n]取消'; Value = 'no' }
    )
    $confirm = Select-Horizontal -Options $confirmOpts -Prompt '' -InitialIndex 0
    if ($null -eq $confirm -or $confirm -ne 'yes') {
        Write-Host "  $(col_a_text_muted '已取消。')"
        return
    }

    Write-Host ""
    Write-Host "  $(col_a_title '开始播撒')"
    Write-Host ""
    $srcLong = ConvertTo-LongPath $srcPath
    $ok = 0; $fail = 0
    foreach ($dir in $toCopy) {
        $dst = Join-Path $dir $fileName
        try {
            [System.IO.File]::Copy($srcLong, (ConvertTo-LongPath $dst), $true)
            $ok++
        } catch {
            Write-Host "  $(col_a_error ('❌ ' + $dst + ' 失败：' + $_.Exception.Message))"
            $fail++
        }
    }

    Write-Host ""
    Write-Host "  $(col_a_line (sep))"
    $summary = '完成：成功 ' + $ok + ' 个'
    if ($skipCount -gt 0) { $summary += ' ｜ 跳过 ' + $skipCount + ' 个' }
    if ($fail -gt 0) { $summary += ' ｜ 失败 ' + $fail + ' 个' }
    Write-Host "  $(col_a_success $summary)"
    Write-Host ""
    Wait-AnyKey "  按任意键返回..."
}
# ========== 主循环 ==========
while ($true) {

    Clear-Screen
    Write-Host ""

    $cwdDisplay = $PWD.ProviderPath
    if ($cwdDisplay.Length -gt 78) {
        $cwdDisplay = $cwdDisplay.Substring(0, 38) + '…' + $cwdDisplay.Substring($cwdDisplay.Length - 38)
    }

    Write-Host "  $(col_a_title ('nfo_sync_clean.ps1 — Emby nfo 同步 / 孤立清理 / 播撒'))"
    Write-Host "  $(col_a_line (sep))"
    Write-Host ""
    Write-Host "  $(col_a_text_muted '处理文件夹：')$(col_a_text $cwdDisplay)"
    Write-Host ""
    Write-Host "  $(col_a_text_muted '把与视频同名的 nfo 内部 <title>/<sorttitle> 刷新为视频文件名（不含扩展名）')"
    Write-Host "  $(col_a_text_muted '孤立清理：删除无同名视频的 nfo / 图片，默认跳过，删除前生成 .bak')"
    Write-Host "  $(col_a_text_muted '播撒：把指定文件复制到所有子文件夹（跳过文件夹可选）')"
    Write-Host ""

    Show-MenuTitle '功能选择'
    $funcOpts = @(
        @{ Label = '[1] NFO 同步'; Value = 'sync' }
        @{ Label = '[2] 孤立清理'; Value = 'orphan' }
        @{ Label = '[3] 播撒文件'; Value = 'scatter' }
        @{ Label = '[q] 返回主菜单'; Value = 'exit' }
    )
    $func = Select-Horizontal -Options $funcOpts -Prompt '' -InitialIndex 0
    if ($null -eq $func -or $func -eq 'exit') { return }

    if ($func -eq 'orphan') {
        # 孤立清理只在当前文件夹进行：子文件夹里可能有与视频无关的图片/素材文件夹，递归极易误删
        Invoke-OrphanCleanup -Groups (Get-FilesByDirectory -Files @(Get-ScopeFiles -Recurse $false)) -ShowListTxt:$false
        Wait-AnyKey "  按任意键返回..."
        continue
    }

    if ($func -eq 'scatter') {
        Invoke-EmbyIgnoreScatter -Root $PWD.ProviderPath
        continue
    }

    # ---- NFO 同步：递归开关（默认关；不记忆，仅本次有效）----
    $recOpts = @(
        @{ Label = '[n]仅当前文件夹（默认）'; Value = 'no' }
        @{ Label = '[y]递归子文件夹'; Value = 'yes' }
    )
    $recPick = Select-Horizontal -Options $recOpts -Prompt '' -InitialIndex 0
    if ($null -eq $recPick) { continue }
    $doRecurse = ($recPick -eq 'yes')

    if ($doRecurse) {
        Write-Host "  $(col_a_text_muted '正在递归扫描子文件夹，文件多时会比较慢...')"
    }
    $allFiles = @(Get-ScopeFiles -Recurse $doRecurse)
    $groups   = Get-FilesByDirectory -Files $allFiles
    if ($doRecurse) {
        Write-Host "  $(col_a_text_muted "扫描完成：$($allFiles.Count) 个文件 / $($groups.Count) 个文件夹")"
    }

    # ---- 扫描配对（当前目录或递归；配对按同目录进行）----
    $workItems = @(Get-NfoWorkItems -Groups $groups)


    if ($workItems.Count -eq 0) {
        Write-Host "  $(col_a_warning ('⚠  当前文件夹没有找到【视频 + 同名 nfo】配对。'))"
        Wait-AnyKey
        exit 0
    }

    # ---- 预览表 ----
    # ---- 需修改列表（按文件夹分组，前 5 组；超过 5 组生成 txt）----
    $needPairs = Show-NfoPendingList -WorkItems $workItems -IsRecurse $doRecurse
    if ($needPairs -eq 0) {
        # 全部一致时无需选择处理方式，直接返回功能选择
        Wait-AnyKey "  $(col_a_text_muted '按任意键返回...')"
        continue
    }

    # ---- 模式选择 ----
    Write-Host "  $(col_a_text ('处理方式：'))"
    Write-Host "  $(col_a_line (sep_weak))"

    $modeOpts = @(
        @{ Label = "[y]修改不一致的nfo内部名称（推荐）"; Value = "smart" }
        @{ Label = "[s]仅导出日志（不改动）"; Value = "log" }
        @{ Label = "[q/Esc]退出"; Value = "exit" }
    )
    $modeResult = Select-Horizontal -Options $modeOpts -Prompt "" -InitialIndex 0
    if ($null -eq $modeResult -or $modeResult -eq 'exit') { exit 0 }

    $ts = Get-Date -Format "yyyyMMdd_HHmmss"
    # 两种日志分开命名：预览日志（未修改文件） / 执行结果日志
    # 必须用 ${ts}："_" 属于变量名字符，写成 $ts_preview 会被解析成另一个变量
    $previewLog = Join-Path $PWD.ProviderPath "nfo_map_${ts}_preview.txt"
    $resultLog  = Join-Path $PWD.ProviderPath "nfo_map_${ts}_result.txt"

    if ($modeResult -eq 'log') {
        $lines = @("# nfo 同步预览日志（未修改任何文件）", "# 视频`tNfo文件`t旧title`t旧sorttitle`t目标值")
        foreach ($wi in $workItems) {
            $ot  = if ($null -ne $wi.OldTitle) { $wi.OldTitle } else { "" }
            $ost = if ($null -ne $wi.OldSortTitle) { $wi.OldSortTitle } else { "" }
            $lines += "$($wi.VideoName)`t$($wi.NfoFile)`t$ot`t$ost`t$($wi.NewBaseName)"
        }
        $lines | Out-File -FilePath $previewLog -Encoding utf8
        Write-Host "  $(col_a_success ('✅  已输出预览日志（未改动）：' + $previewLog))"
        Wait-AnyKey
        continue
    }


    # ---- 执行 ----
    Write-Host ""
    Write-Host "  $(col_a_title ('开始刷新 nfo 内部标签'))"
    Write-Host ""
    Write-Host "  $(col_a_success '✓ 仅修改内外不一致的 nfo')"
    Write-Host ""

    $resultItems = @()
    $logLines = @("# nfo 同步执行日志", "# 视频`tNfo文件`t旧title`t旧sorttitle`t目标值`t状态")

    foreach ($wi in $workItems) {

        if (-not $wi.Readable) {
            Write-Host "  $(col_a_error "❌ $($wi.NfoFile) | 编码无法识别或系统缺少 GB18030，跳过")"
            $resultItems += [PSCustomObject]@{ NfoFile = $wi.NfoFile; NfoFullPath = $wi.NfoFullPath
                                               NewValue = $wi.NewBaseName; OldTitle = $wi.OldTitle; Status = 'Error' }
            $logLines += "$($wi.VideoName)`t$($wi.NfoFile)`t`t`t$($wi.NewBaseName)`tError-Encoding"
            continue
        }

        $isDifferent = ($null -ne $wi.OldTitle) -and ($wi.OldTitle.Trim() -ne $wi.NewBaseName.Trim())

        if (-not $isDifferent) {
            # 内外一致的静默跳过（不打印，避免刷屏）；仍记录到结果与日志
            $resultItems += [PSCustomObject]@{ NfoFile = $wi.NfoFile; NfoFullPath = $wi.NfoFullPath
                                               NewValue = $wi.NewBaseName; OldTitle = $wi.OldTitle; Status = 'Skipped-Same' }
            $logLines += "$($wi.VideoName)`t$($wi.NfoFile)`t$($wi.OldTitle)`t$($wi.OldSortTitle)`t$($wi.NewBaseName)`tSkipped-Same"
            continue
        }

        try {
            $bytes = [System.IO.File]::ReadAllBytes($wi.NfoFullPath)
            $enc = Get-NfoEncoding -Bytes $bytes
            if ($null -eq $enc) {
                Write-Host "  $(col_a_error "❌ $($wi.NfoFile) | 编码无法识别，跳过")"
                $resultItems += [PSCustomObject]@{ NfoFile = $wi.NfoFile; NfoFullPath = $wi.NfoFullPath
                                                   NewValue = $wi.NewBaseName; OldTitle = $wi.OldTitle; Status = 'Error' }
                continue
            }
            $text = $enc.GetString($bytes)

            $safeTitle = Format-SafeXmlTitle -Title $wi.NewBaseName

            $modified = $false
            if ($text -match '<title\b[^>]*>.*?</title>') {
                $text = $text -replace '<title\b[^>]*>.*?</title>', "<title>$safeTitle</title>"
                $modified = $true
            }
            if ($text -match '<sorttitle\b[^>]*>.*?</sorttitle>') {
                $text = $text -replace '<sorttitle\b[^>]*>.*?</sorttitle>', "<sorttitle>$safeTitle</sorttitle>"
                $modified = $true
            }

            if (-not $modified) {
                Write-Host "  $(col_a_text_muted "⚪ $($wi.NfoFile) | 未找到标签，跳过")"
                $resultItems += [PSCustomObject]@{ NfoFile = $wi.NfoFile; NfoFullPath = $wi.NfoFullPath
                                                   NewValue = $wi.NewBaseName; OldTitle = $wi.OldTitle; Status = 'Skipped' }
                $logLines += "$($wi.VideoName)`t$($wi.NfoFile)`t$($wi.OldTitle)`t$($wi.OldSortTitle)`t$($wi.NewBaseName)`tSkipped-NoTag"
                continue
            }

            # 备份：已存在则不覆盖，保留最早的原始版本；标准名失败时回退“原名减末尾10字符 + .nfo.bak”
            $bakPath = $wi.NfoFullPath + ".bak"
            $srcLong = ConvertTo-LongPath $wi.NfoFullPath
            $bakLong = ConvertTo-LongPath $bakPath
            if (-not [System.IO.File]::Exists($bakLong)) {
                $backupOk = $false
                $backupErr = $null
                try {
                    [System.IO.File]::Copy($srcLong, $bakLong, $true)
                    $backupOk = $true
                } catch {
                    $backupErr = $_.Exception.Message
                    # 回退：文件名过长导致 .bak 写不进去时，用截断名（原名去掉末尾 10 字符 + .nfo.bak）
                    $nfoDir  = [System.IO.Path]::GetDirectoryName($wi.NfoFullPath)
                    $nfoName = [System.IO.Path]::GetFileName($wi.NfoFullPath)
                    $cut = [Math]::Max(0, $nfoName.Length - 10)
                    $shortName = $nfoName.Substring(0, $cut)
                    if ([string]::IsNullOrWhiteSpace($shortName)) { $shortName = 'bak' }
                    $bakPath = Join-Path $nfoDir ($shortName + '.nfo.bak')
                    $bakLong = ConvertTo-LongPath $bakPath
                    try {
                        [System.IO.File]::Copy($srcLong, $bakLong, $true)
                        $backupOk = $true
                    } catch {
                        $backupErr = $_.Exception.Message
                    }
                }
                if ($backupOk) {
                    Write-Host "  $(col_a_text_muted "📋 已备份：$bakPath")"
                } else {
                    Write-Host "  $(col_a_error "❌ $($wi.NfoFile) | 备份失败，已跳过写入（文件名过长或含非法字符）：$backupErr")"
                    $resultItems += [PSCustomObject]@{ NfoFile = $wi.NfoFile; NfoFullPath = $wi.NfoFullPath
                                                       NewValue = $wi.NewBaseName; OldTitle = $wi.OldTitle; Status = 'Error' }
                    $logLines += "$($wi.VideoName)`t$($wi.NfoFile)`t$($wi.OldTitle)`t$($wi.OldSortTitle)`t$($wi.NewBaseName)`tError-Backup"
                    continue
                }
            }

            [System.IO.File]::WriteAllBytes($wi.NfoFullPath, $enc.GetBytes($text))

            $oldTrim = if ($null -ne $wi.OldTitle) { $wi.OldTitle.Trim() } else { "" }
            if ($oldTrim -eq $wi.NewBaseName.Trim()) {
                Write-Host "  $(col_a_success "✅ $($wi.NfoFile) | 已一致（已重写）")"
            } else {
                Write-Host "  $(col_a_success "✅ $($wi.NfoFile) | title/sorttitle → $($wi.NewBaseName)")"
            }

            $resultItems += [PSCustomObject]@{ NfoFile = $wi.NfoFile; NfoFullPath = $wi.NfoFullPath
                                               NewValue = $wi.NewBaseName; OldTitle = $wi.OldTitle; Status = 'Modified'; BakPath = $bakPath }
            $logLines += "$($wi.VideoName)`t$($wi.NfoFile)`t$($wi.OldTitle)`t$($wi.OldSortTitle)`t$($wi.NewBaseName)`tModified"
        }
        catch {
            Write-Host "  $(col_a_error "❌ $($wi.NfoFile) | 失败：$_")"
            $resultItems += [PSCustomObject]@{ NfoFile = $wi.NfoFile; NfoFullPath = $wi.NfoFullPath
                                               NewValue = $wi.NewBaseName; OldTitle = $wi.OldTitle; Status = 'Error' }
            $logLines += "$($wi.VideoName)`t$($wi.NfoFile)`t`t`t$($wi.NewBaseName)`tError"
        }
    }

    # ---- 结果表（只显示实际修改/失败/无标签；一致跳过不刷屏）----
    $shownItems = @($resultItems | Where-Object { $_.Status -ne 'Skipped-Same' })
    $sameSkip = @($resultItems | Where-Object { $_.Status -eq 'Skipped-Same' }).Count

    Write-Host ""
    Write-Host "  $(col_a_title ('处理结果'))"
    Write-Host "  $(col_a_line (sep_weak))"
    Write-Host ""

    if ($shownItems.Count -gt 0) {
        Show-TableHeader -H2 "NFO 文件" -H3 "旧 <title>" -H4 "写入值"

        $ridx = 1
        foreach ($ri in $shownItems) {
            $old = if ($null -eq $ri.OldTitle) { "[无标签]" } else { $ri.OldTitle }
            $opText = switch ($ri.Status) {
                'Modified'       { "$(col_a_success '[已修改]')" }
                'Skipped'        { "$(col_a_text_muted '[无标签]')" }
                default          { "$(col_a_error '[失败]')" }
            }
            $row = (PadTo ("{0,-3}" -f $ridx) $script:W1) +
                   (Format-Cell $ri.NfoFile $script:W2) +
                   (Format-Cell $old $script:W3) +
                   (Format-Cell $ri.NewValue $script:W4) +
                   $opText
            Write-Host ("  " + $row)
            $ridx++
        }
        Write-Host "  $(col_a_line $tableSep)"
    } else {
        Write-Host "  $(col_a_success '✅  本次没有需要变更的 nfo（全部内外一致）。')"
    }

    if ($sameSkip -gt 0) {
        Write-Host "  $(col_a_text_muted "另有 $sameSkip 组内外一致，已跳过")"
    }

    # ---- 事后菜单 ----
    $modifiedCount = ($resultItems | Where-Object { $_.Status -eq 'Modified' }).Count

    Write-Host ""
    Write-Host ""
    Write-Host "  $(col_a_title ('后续操作选项'))"
    Write-Host "  此处若不选择撤销，修改内容的nfo可以通过前面生成的bak自行还原"
    Write-Host "  若有需要，可按s保存处理日志后再退出"
    Write-Host "  $(col_a_line (sep_weak))"

    $postOpts = @(
        @{ Label = "[u]撤销本次修改"; Value = "undo" }
        @{ Label = "[s]保存处理日志txt"; Value = "save" }
        @{ Label = "[q/Esc]退出，不撤销也不保存txt，就这么定了~ "; Value = "exit" }
    )
    $postResult = Select-Horizontal -Options $postOpts -Prompt "" -InitialIndex 0 -RequireExplicit
    if ($null -eq $postResult) { exit 0 }

    if ($postResult -eq 'undo') {
        Write-Host ""
        Write-Host "  $(col_a_warning ('⚠️  开始撤销，从 .bak 还原 nfo 内容...'))"
        $undoOk = 0; $undoFail = 0

        foreach ($ri in $resultItems) {
            if ($ri.Status -ne 'Modified') { continue }
            $bakPath = if ($ri.PSObject.Properties['BakPath'] -and $ri.BakPath) { $ri.BakPath } else { $ri.NfoFullPath + ".bak" }
            if (-not [System.IO.File]::Exists((ConvertTo-LongPath $bakPath))) {
                Write-Host "  $(col_a_error "❌ $($ri.NfoFile) | 备份不存在")"
                $undoFail++
                continue
            }
            try {
                [System.IO.File]::Copy((ConvertTo-LongPath $bakPath), (ConvertTo-LongPath $ri.NfoFullPath), $true)
                [System.IO.File]::Delete((ConvertTo-LongPath $bakPath))
                Write-Host "  $(col_a_success "↩ $($ri.NfoFile) | 已还原")"
                $undoOk++
            } catch {
                Write-Host "  $(col_a_error "❌ $($ri.NfoFile) | 还原失败：$_")"
                $undoFail++
            }
        }

        Write-Host ""
        if ($undoOk -eq 0 -and $undoFail -eq 0) {
            Write-Host "  $(col_a_text_muted '⚪ 本次没有修改过文件，无需撤销')"
        } else {
            Write-Host "  $(col_a_text ('撤销完成，成功：'))$(col_a_success "$undoOk")$(col_a_text ' ｜失败：')$(col_a_error "$undoFail")"
        }
        Write-Host ""
        Wait-AnyKey "  $(col_a_text_muted '按任意键返回菜单...')"
    }
    elseif ($postResult -eq 'save') {
        $logLines | Out-File -FilePath $resultLog -Encoding utf8
        Write-Host "  $(col_a_success ('✅  已保存执行结果日志：' + $resultLog))"
        Write-Host ""
        Wait-AnyKey "  $(col_a_text_muted '按任意键返回菜单...')"
    }

    continue
}
