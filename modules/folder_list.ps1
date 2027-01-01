<#
Copyright (c) 2026 IVES
本项目采用 GPL-3.0 开源协议，详见仓库根目录 LICENSE

============================================================
folder_list.ps1 — 文件夹列表导出
============================================================
v1.0：把当前文件夹下的文件名 / 文件夹名写入当前文件夹的 list.txt。
v1.1：递归时增加「递归层级」输入：回车 = 无限（默认），可输入 1/2/3…
     （第 N 层 = 只导出到第 N 级子文件夹，1 = 只含一级子文件夹）。
v1.2：清单排版调整——根名后加 50 个 = 的分隔线；文件夹名末尾加反斜杠；
     递归段用行首缩进表达层级（最多缩两级），段内容再缩进 2 格。

【输出格式】
    第 1 行：当前文件夹名（不带路径）
    第 2 行：50 个 = 的分隔线，把根名与内容隔开
    其后：一行一个子项；文件名原样，文件夹名末尾加 \
    递归时每个文件夹单独成段，段头也是「文件夹名\」，
    用行首缩进表达层级（最多缩两级，更深的沿用两级）

    Public_Staging
    ==================================================
    01 开场.mp4
    cover.jpg
    花絮\
    字幕\

    花絮\
      a.mp4
      2020\

      2020\
        c.mp4

【行为约定】
    1、子项顺序：文件在前、文件夹在后，组内自然排序（01 → 02 → 10）；
    2、默认仅当前文件夹；递归时每个文件夹单独成段，段头写相对路径，
       段内是该文件夹的直接子项（空文件夹只在父段里出现）；
       递归层级可选：回车 = 无限，输入 1/2/3… = 只到第 N 级子文件夹；
    3、跳过隐藏 / 系统文件（desktop.ini、Thumbs.db、.git 等）；
    4、跳过本脚本自己的产物 list.txt / list_时间戳.txt，避免反复运行时自吞；
    5、输出文件名：优先 list.txt；已存在时改用 list_时间.txt，绝不覆盖已有文件，
       因此本模块不做 .bak 备份，撤销即删除本次生成的文件；
    6、编码 UTF-8 带 BOM + CRLF（中文名在记事本 / 命令行下都不乱码）。

【兼容性】PowerShell 5.1 / 7.x，未使用 PS7 专属语法。
#>

# ========== 加载公共 UI 框架 ==========
. (Join-Path $PSScriptRoot "ui\ui.ps1")

# ========== 自然排序 ==========
# 01 → 02 → 10，而不是字典序下 10 排在 2 前面
function Get-SortKey {
  param([string]$Name)
  $sb = New-Object System.Text.StringBuilder
  $last = 0
  foreach ($m in [regex]::Matches($Name, '\d+')) {
    [void]$sb.Append($Name.Substring($last, $m.Index - $last))
    [void]$sb.Append($m.Value.PadLeft(10, '0'))
    $last = $m.Index + $m.Length
  }
  [void]$sb.Append($Name.Substring($last))
  return $sb.ToString()
}

# ========== 首行显示的文件夹名 ==========
# 只取名、不带路径。注意 UNC 共享根（\\nas\media）被 .NET 当成"根目录"，
# GetFileName 会返回空串，此时自己取最后一段，否则会把整条 UNC 路径写进首行。
function Get-RootDisplayName {
  param([string]$Root)

  $trimmed = $Root.TrimEnd('\')
  $name = [System.IO.Path]::GetFileName($trimmed)
  if (-not [string]::IsNullOrEmpty($name)) { return $name }

  $parts = @($trimmed.Split('\') | Where-Object { -not [string]::IsNullOrEmpty($_) })
  if ($parts.Count -gt 0) { return $parts[$parts.Count - 1] }
  return $Root
}

# ========== 单个文件夹的子项（文件在前、文件夹在后） ==========
function Get-DirSection {
  param([string]$Dir, [string]$Display, [int]$Level = 0)

  $files = New-Object System.Collections.Generic.List[string]
  $subs  = New-Object System.Collections.Generic.List[object]

  foreach ($p in [System.IO.Directory]::GetFiles($Dir)) {
    $n = [System.IO.Path]::GetFileName($p)
    # 跳过本脚本自己的产物（list.txt / list_20261207_205017.txt / list_..._2.txt）
    if ($n -match '^list(_\d{8}_\d{6}(_\d+)?)?\.txt$') { continue }
    try { $attr = [System.IO.File]::GetAttributes($p) } catch { continue }
    if ($attr -band [System.IO.FileAttributes]::Hidden) { continue }
    if ($attr -band [System.IO.FileAttributes]::System) { continue }
    $files.Add($n)
  }

  foreach ($p in [System.IO.Directory]::GetDirectories($Dir)) {
    $n = [System.IO.Path]::GetFileName($p)
    try { $attr = [System.IO.File]::GetAttributes($p) } catch { continue }
    if ($attr -band [System.IO.FileAttributes]::Hidden) { continue }
    if ($attr -band [System.IO.FileAttributes]::System) { continue }
    $subs.Add([PSCustomObject]@{ Name = $n; FullPath = $p })
  }

  $sortedFiles = @($files | Sort-Object { Get-SortKey $_ })
  $sortedSubs  = @($subs  | Sort-Object { Get-SortKey $_.Name })

  $lines = New-Object System.Collections.Generic.List[string]
  foreach ($f in $sortedFiles) { $lines.Add($f) }
  foreach ($s in $sortedSubs)  { $lines.Add($s.Name + '\') }

  return [PSCustomObject]@{
    Display   = $Display
    Level     = $Level
    Lines     = @($lines)
    SubDirs   = $sortedSubs
    FileCount = $sortedFiles.Count
    DirCount  = $sortedSubs.Count
  }
}

# ========== 拼装清单内容 ==========
# 扫描与拼装全部集中在这里，与界面解耦，便于单独测试
function Build-ListLines {
  param([string]$Root, [bool]$Recurse, [int]$MaxDepth = 0)   # MaxDepth = 0 表示无限

  $rootName = Get-RootDisplayName -Root $Root

  $rootSection = Get-DirSection -Dir $Root -Display $rootName

  # 递归：父先子后收集所有"有内容"的子文件夹段；MaxDepth > 0 时到层即止
  $childSections = New-Object System.Collections.Generic.List[object]
  if ($Recurse) {
    $queue = New-Object System.Collections.Generic.Queue[object]
    foreach ($s in $rootSection.SubDirs) {
      $queue.Enqueue([PSCustomObject]@{ Dir = $s.FullPath; Name = $s.Name; Level = 1 })
    }
    while ($queue.Count -gt 0) {
      $cur = $queue.Dequeue()
      $sec = $null
      try { $sec = Get-DirSection -Dir $cur.Dir -Display $cur.Name -Level $cur.Level } catch { continue }
      if ($null -eq $sec) { continue }
      if ($sec.Lines.Count -gt 0) { $childSections.Add($sec) }
      # 已到指定层级，不再往下收集子文件夹
      if ($MaxDepth -gt 0 -and $cur.Level -ge $MaxDepth) { continue }
      foreach ($s in $sec.SubDirs) {
        $queue.Enqueue([PSCustomObject]@{ Dir = $s.FullPath; Name = $s.Name; Level = ($cur.Level + 1) })
      }
    }
  }

  $lines = New-Object System.Collections.Generic.List[string]
  $lines.Add($rootName)
  $lines.Add('=' * 50)          # 根名与内容之间的分隔线
  foreach ($l in $rootSection.Lines) { $lines.Add($l) }
  foreach ($sec in $childSections) {
    # 缩进封顶两级：一级段头 0 / 内容 2；二级及更深段头 2 / 内容 4
    $lvl        = [Math]::Min($sec.Level, 2)
    $headIndent = ' ' * (($lvl - 1) * 2)
    $bodyIndent = ' ' * ($lvl * 2)
    $lines.Add('')
    $lines.Add($headIndent + $sec.Display + '\')
    foreach ($l in $sec.Lines) { $lines.Add($bodyIndent + $l) }
  }

  $fileTotal = $rootSection.FileCount
  $dirTotal  = $rootSection.DirCount
  foreach ($sec in $childSections) {
    $fileTotal += $sec.FileCount
    $dirTotal  += $sec.DirCount
  }

  return [PSCustomObject]@{
    Lines     = @($lines)
    FileCount = $fileTotal
    DirCount  = $dirTotal
  }
}

# ========== 主循环 ==========
while ($true) {

  Clear-Screen
  Write-Host ""

  $maxDepth = 0          # 0 = 无限递归
  $depthText = '无限递归'
  $root = $PWD.ProviderPath
  $cwdDisplay = $root
  if ($cwdDisplay.Length -gt 78) {
    $cwdDisplay = $cwdDisplay.Substring(0, 38) + '…' + $cwdDisplay.Substring($cwdDisplay.Length - 38)
  }

  Write-Host "  $(col_a_title 'folder_list.ps1 — 文件夹列表导出')"
  Write-Host "  $(col_a_line (sep))"
  Write-Host ""
  Write-Host "  $(col_a_text_muted '处理文件夹：')$(col_a_text $cwdDisplay)"
  Write-Host ""
  Write-Host "  $(col_a_text_muted '把当前文件夹的文件名 / 文件夹名写入 list.txt')"
  Write-Host "  $(col_a_text_muted '已存在 list.txt 时改用 list_时间.txt')"
  Write-Host ""

  # ---- 扫描范围 ----
  Write-Host "  $(col_a_text '扫描范围：')"
  Write-Host "  $(col_a_line (sep_weak))"

  $scopeOpts = @(
    @{ Label = "[n]仅当前文件夹"; Value = "flat" }
    @{ Label = "[y]递归所有子文件夹"; Value = "recurse" }
    @{ Label = "[q/Esc]退出"; Value = "exit" }
  )
  $scopeResult = Select-Horizontal -Options $scopeOpts -Prompt "" -InitialIndex 0
  if ($null -eq $scopeResult -or $scopeResult -eq 'exit') { exit 0 }
  $doRecurse = ($scopeResult -eq 'recurse')

  Write-Host ""
  if ($doRecurse) { Write-Host "  $(col_a_success '✅  递归子文件夹，每个文件夹单独成段')" }
  else            { Write-Host "  $(col_a_success '✅  仅导出当前文件夹')" }

  # ---- 递归层级（仅递归时询问；回车 / 0 = 无限） ----
  if ($doRecurse) {
    Write-Host ""
    Write-Host "  $(col_a_text '递归层级：')"
    Write-Host "  $(col_a_line (sep_weak))"
    Write-Host "  $(col_a_text_muted '回车 = 无限；输入 1/2/3… = 只到第 N 级子文件夹（1 = 只含一级）')"
    while ($true) {
      # Read-Host 会自动在提示后补 ": "，此处不要再写冒号
      $depthInput = Read-Host "  递归层级（回车=无限，q=重选）"
      if ($null -eq $depthInput) { $depthInput = '' }
      $depthInput = $depthInput.Trim()
      if ($depthInput -match '^[qQ]$') { $maxDepth = -1; break }
      if ($depthInput -eq '') { $maxDepth = 0; $depthText = '无限递归'; break }
      if ($depthInput -match '^\d+$') {
        $n = [int]$depthInput
        if ($n -eq 0) { $maxDepth = 0; $depthText = '无限递归' }
        else          { $maxDepth = $n; $depthText = "递归 $n 层" }
        break
      }
      Write-Host "  $(col_a_warning '⚠  请输入正整数（回车=无限，q=重新选择）')"
    }
    if ($maxDepth -eq -1) { continue }   # q → 回开头重选扫描范围
    Write-Host "  $(col_a_text_muted '已选：')$(col_a_success $depthText)"
  }
  $scopeText = if ($doRecurse) { $depthText } else { '仅当前文件夹' }

  # ---- 扫描 + 拼装 ----
  Write-Host ""
  Write-Host "  $(col_a_text_muted '正在扫描，请稍候...')"

  try {
    $built = Build-ListLines -Root $root -Recurse $doRecurse -MaxDepth $maxDepth
  } catch {
    Write-Host "  $(col_a_error ('[错误] 扫描失败：' + $_.Exception.Message))"
    Wait-AnyKey "  按任意键退出..."
    exit 1
  }

  $out       = @($built.Lines)
  $fileTotal = $built.FileCount
  $dirTotal  = $built.DirCount

  # ---- 预览 ----
  $maxShow = 20
  Write-Host ""
  Write-Host "  $(col_a_title '清单预览')"
  Write-Host "  $(col_a_line (sep_weak))"
  $showCount = [Math]::Min($maxShow, $out.Count)
  for ($i = 0; $i -lt $showCount; $i++) {
    $line = $out[$i]
    if ([string]::IsNullOrEmpty($line)) { Write-Host "" }
    else { Write-Host "  $(col_a_text $line)" }
  }
  if ($out.Count -gt $maxShow) {
    Write-Host "  $(col_a_text_muted ('  … 还有 ' + ($out.Count - $maxShow) + ' 行未显示'))"
  }
  Write-Host "  $(col_a_line (sep_weak))"
  Write-Host "  $(col_a_text_muted '共 ')$(col_a_success $out.Count)$(col_a_text_muted ' 行 ｜ 文件：')$(col_a_success $fileTotal)$(col_a_text_muted ' ｜ 文件夹：')$(col_a_success $dirTotal)$(col_a_text_muted ' ｜ 范围：')$(col_a_success $scopeText)"
  Write-Host ""

  # ---- 确认（R1 执行优先） ----
  $execOpts = @(
    @{ Label = "[y]写入清单"; Value = "exec" }
    @{ Label = "[n]取消"; Value = "cancel" }
  )
  $execResult = Select-Horizontal -Options $execOpts -Prompt "" -InitialIndex 0
  if ($null -eq $execResult -or $execResult -eq 'cancel') {
    Write-Host "  $(col_a_text_muted '已取消，未写入任何文件。')"
    Write-Host ""
    Wait-AnyKey "  $(col_a_text_muted '按任意键返回开头...')"
    continue
  }

  # ---- 写入 ----
  $targetPath = Join-Path $root 'list.txt'
  $usedFallback = $false
  if (Test-Path -LiteralPath $targetPath) {
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $targetPath = Join-Path $root ("list_{0}.txt" -f $stamp)
    $dup = 2
    while (Test-Path -LiteralPath $targetPath) {
      $targetPath = Join-Path $root ("list_{0}_{1}.txt" -f $stamp, $dup)
      $dup++
    }
    $usedFallback = $true
  }

  try {
    $enc  = New-Object System.Text.UTF8Encoding($true)   # $true = 带 BOM
    $text = ($out -join "`r`n") + "`r`n"
    [System.IO.File]::WriteAllText($targetPath, $text, $enc)
  } catch {
    Write-Host ""
    Write-Host "  $(col_a_error ('[错误] 写入失败：' + $_.Exception.Message))"
    Write-Host ""
    Wait-AnyKey "  $(col_a_text_muted '按任意键退出...')"
    exit 1
  }

  Write-Host ""
  Write-Host "  $(col_a_success ('✅  已写入：' + $targetPath))"
  if ($usedFallback) {
    Write-Host "  $(col_a_warning '⚠  已存在 list.txt，本次改用带时间戳的文件名，未覆盖原文件')"
  }

  # ---- 事后菜单（R2 事后兜底） ----
  Write-Host ""
  Write-Host ""
  Write-Host "  $(col_a_title '后续操作选项')"
  Write-Host "  $(col_a_text_muted '撤销会删除本次生成的清单文件，不影响其它文件')"
  Write-Host ""
  $postOpts = @(
    @{ Label = "[u]撤销"; Value = "undo" }
    @{ Label = "[q/Esc]退出"; Value = "exit" }
  )
  $postResult = Select-Horizontal -Options $postOpts -Prompt "" -InitialIndex 0 -RequireExplicit
  if ($null -eq $postResult -or $postResult -eq 'exit') { exit 0 }

  if ($postResult -eq 'undo') {
    Write-Host ""
    try {
      [System.IO.File]::Delete($targetPath)
      Write-Host "  $(col_a_success ('[撤销OK] 已删除：' + $targetPath))"
    } catch {
      Write-Host "  $(col_a_error ('[撤销失败] ' + $_.Exception.Message))"
    }
    Write-Host ""
    Wait-AnyKey "  $(col_a_text_muted '按任意键退出...')"
    exit 0
  }
}
