# 变更日志

> **版本说明**：本工具集自 **v6.0** 起启用整体版本号；各脚本仍保留自己的版本号，
> 对应关系见文末「模块版本对照表」。
> v6.0 之前的演进按模块归档在「历史版本」一节。

---

## v6.13 — 2027-01-01

### 一句话概括

清理工具改为「先选类型再扫描」的四类二级菜单，并更名为「清理 TT 生成文件」；协议由 MIT 切换为 GPL-3.0，全部脚本与 README 补齐版权头；新增清理对象说明文档。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | `clean_temp` | **清理类型二级菜单** —— `.embyignore` / `*.bak` / CSV / TXT 四选一；只扫描并清理所选类型（要清多类就重复运行），不再把所有候选混在一起（`Get-CleanCandidates` 增加 `-KindFilter` 过滤） |
| 2 | `docs` | 新增 `docs\TT生成文件与清理说明.md` —— 记录四类清理对象（怎么生成、文件名示例、匹配前缀）、不清理的产物、清理行为与匹配规则位置 |
| 3 | 版权 | 全部 17 个 `.ps1` 与 2 个 `.bat` 顶部加版权头（`Copyright (c) 2026 IVES` / GPL-3.0 声明）；`nfo_export.ps1` 因顶部注释块是 PowerShell 注释帮助，版权行放在该注释块末尾以保留 `Get-Help` |
| 4 | README | 「关于本项目」补 `Copyright © 2026 IVES`、项目地址、GPL-3.0 说明；文件清单新增清理说明文档 |

---

### 变更

| # | 模块 | 内容 |
|---|---|---|
| 1 | 协议 | `LICENSE` 由 MIT 改为 GPL-3.0 官方全文（35,149 字节）；**自 v6.13 起按 GPL-3.0 分发，v6.12 及更早版本仍为 MIT** |
| 2 | `clean_temp` | 名称由「清理 TT 临时文件」改为「清理 TT 生成文件」（`.embyignore` 不算临时文件）；主菜单 `[7]清理工具 TT生成文件`、模块标题与说明同步 |
| 3 | README | 功能模块表行 7 更新为类型二级菜单描述 |

---

### 模块版本对照表（v6.13）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\ui\ui.ps1` | v7.2 | 790 | ✅ |
| `modules\common\common.ps1` | v1.2 | 221 | ✅ |
| `modules\time_add.ps1` | v5.37 | 1605 | ✅ |
| `modules\time_clear.ps1` | v1.2 | 862 | ✅ |
| `modules\nfo_sync_clean.ps1` | v5.1 | 1064 | ✅ |
| `modules\cn_to_arabic.ps1` | v2.1 | 283 | ✅ |
| `modules\ext_lower.ps1` | v2.1 | 276 | ✅ |
| `modules\lnk_replace.ps1` | v2.1 | 404 | ✅ |
| `modules\folder_list.ps1` | v1.2 | 352 | ✅ |
| `modules\video_tool.ps1` | v1.14 | 3086 | ✅ |
| `modules\clean_temp.ps1` | v1.2 | 336 | ✅ |
| `install.ps1` | v2.4 | 489 | ✅ |
| `tt.ps1` | v4.4 | 276 | ✅ |

---
---

## v6.12 — 2027-01-01

### 一句话概括

新增主菜单 `[7]` 清理工具（清理 TT 临时文件：`.embyignore` / `*.bak` / TT 命名 CSV-TXT），并把「新增产物文件时同步清理匹配规则」写成维护约定；`tools\放置说明.txt` 补充可选目录说明。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | `clean_temp`（新） | **主菜单 `[7]` 清理工具** —— 清理当前文件夹（可选递归）里 TT 生成的临时文件：`.embyignore`、`*.bak`、TT 命名的 CSV / TXT；扫描后显示分类统计与候选清单 |
| 2 | `clean_temp` | **两种清理方式** —— 默认 `[p]` 逐个文件预览确认（`[d]`删除 / `[s]`保留 / `[q]`结束）；可选 `[a]` 不预览直接全部删除（先弹风险提示，确认默认取消） |
| 3 | `clean_temp` | **删除方式** —— 本地路径移入回收站（可恢复）；UNC/SMB 或网络驱动器在首屏和删除前明确提示「回收站不可用，将永久删除」 |
| 4 | `clean_temp` | **匹配规则** —— `.embyignore`（精确）、`*.bak`（任意）；CSV 只匹配 `nfo_export_` / `top_finder_全量数据集_` 前缀；TXT 只匹配 TT 前缀（nfo_pending_ / nfo_map_ / rename_map_ / rename_backup_ / time_clear_map_ / list_<时间> / 本文件夹内文件筛选&排序统计_ / 孤立NFO列表_ / 不一致NFO列表_ / 未找到同名视频文件的nfo列表.txt）；不碰视频、nfo、`合并_*.mp4` 与用户自己的 csv/txt |
| 5 | `tt.ps1` | 主菜单约定：`[7]` 清理工具固定在 `[0]` 之前最后一位；以后新增主菜单项时给它重新编号（注释里已记录）；`[0]` 顺延为最后；底部直达 `[0-7]` |

---

### 变更

| # | 模块 | 内容 |
|---|---|---|
| 1 | 维护约定 | README「文件清单」新增「⚠ 维护约定：新增 / 改名 TT 产物文件时同步清理规则」；`clean_temp.ps1` 文件头与匹配规则旁同步注释；本地 `docs\roadmap.md` 约定追加 |
| 2 | `tools\放置说明.txt` | 补充「PATH 里已有 ffmpeg（winget / 官网等）时本目录可留空」；工具查找顺序 PATH → `tools\` → 工具根目录；明确本目录是可选额外 PATH |
| 3 | README | 主菜单示例加 `[7]` / 直达改 `[0-7]`；功能模块表加 7；子功能脚本 10 → 11 |

---

### 模块版本对照表（v6.12）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\ui\ui.ps1` | v7.2 | 787 | ✅ |
| `modules\common\common.ps1` | v1.2 | 218 | ✅ |
| `modules\time_add.ps1` | v5.37 | 1602 | ✅ |
| `modules\time_clear.ps1` | v1.2 | 859 | ✅ |
| `modules\nfo_sync_clean.ps1` | v5.1 | 1061 | ✅ |
| `modules\cn_to_arabic.ps1` | v2.1 | 280 | ✅ |
| `modules\ext_lower.ps1` | v2.1 | 273 | ✅ |
| `modules\lnk_replace.ps1` | v2.1 | 401 | ✅ |
| `modules\folder_list.ps1` | v1.2 | 349 | ✅ |
| `modules\video_tool.ps1` | v1.14 | 3083 | ✅ |
| `modules\clean_temp.ps1` | v1.0 | 316 | ✅ |
| `install.ps1` | v2.4 | 486 | ✅ |
| `tt.ps1` | v4.4 | 273 | ✅ |

---
---

## v6.11 — 2027-01-01

### 一句话概括

菜单 3 新增「播撒文件」：把指定文件（默认 `.embyignore`）复制到所有子文件夹，支持生成固定模板 `.embyignore`（应对 Emby 新版不再自动隐藏 cover2 等变体图），跳过文件夹可在执行前选择；主菜单命名统一为「XX工具 子项/子项」。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | `nfo_sync_clean` | **功能选择新增 `[3]播撒文件`** —— 把当前文件夹的指定文件（默认 `.embyignore`）复制到所有子文件夹（递归）；跳过文件夹整棵子树（不进入、不复制） |
| 2 | `nfo_sync_clean` | **两种来源** —— `[f]` 选已有文件（`.embyignore` 或自定义文件名）；`[g]` 生成固定模板 `.embyignore`（cover2~5 / thumb2~5 / poster2~5 共 12 行）后播撒，生成前说明 Emby 新版原因 |
| 3 | `nfo_sync_clean` | **跳过文件夹可选项** —— 执行前选择：`[d]` 默认 P/图片/短视频、`[c]` 自定义多个关键词（逗号/空格/中文逗号/顿号/分号分隔，自动去重）、`[n]` 不跳过 |
| 4 | `nfo_sync_clean` | **已有同名文件只问一次** —— 选覆盖则后续全部覆盖，选跳过则后续全部跳过（下次运行重新询问） |
| 5 | `nfo_sync_clean` | 根目录已有 `.embyignore` 时选模板生成：先询问是否覆盖，旧文件备份为 `.embyignore.bak` |

---

### 变更

| # | 模块 | 内容 |
|---|---|---|
| 1 | `tt.ps1` 主菜单 | 统一命名：`[3]Emby工具 nfo同步/孤立清理/播撒`、`[6]视频工具 转码/合并/改封面 （支持无损快速合并）` |
| 2 | `nfo_sync_clean` | 菜单标题改为 `Emby nfo 同步 / 孤立清理 / 播撒`；功能菜单缩短为 `[1] NFO 同步` `[2] 孤立清理` `[3] 播撒文件` `[q] 返回主菜单`，说明行同步 |
| 3 | 文档 | README 菜单示例、模块 3 描述同步 |

---

### 模块版本对照表（v6.11）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\ui\ui.ps1` | v7.2 | 787 | ✅ |
| `modules\common\common.ps1` | v1.2 | 218 | ✅ |
| `modules\time_add.ps1` | v5.37 | 1602 | ✅ |
| `modules\time_clear.ps1` | v1.2 | 859 | ✅ |
| `modules\nfo_sync_clean.ps1` | v5.1 | 1061 | ✅ |
| `modules\cn_to_arabic.ps1` | v2.1 | 280 | ✅ |
| `modules\ext_lower.ps1` | v2.1 | 273 | ✅ |
| `modules\lnk_replace.ps1` | v2.1 | 401 | ✅ |
| `modules\folder_list.ps1` | v1.2 | 349 | ✅ |
| `modules\video_tool.ps1` | v1.14 | 3083 | ✅ |
| `install.ps1` | v2.4 | 486 | ✅ |
| `tt.ps1` | v4.3 | 268 | ✅ |

---
---

## v6.10 — 2027-01-01

### 一句话概括

视频工具新增「提取封面」：有内嵌封面流则无损提取，没有则按时间截取一帧，输出按 Emby 规则命名为 `原名-poster.jpg`。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | `video_tool` | **功能模式新增 `[4]提取封面`** —— 探测视频内嵌封面流（attached_pic）：有则无损提取；没有则按用户输入的时间截取一帧（逐个视频输入，默认第 5 秒，时长 ≤ 5 秒时默认取一半），非法输入重输 |
| 2 | `video_tool` | **Emby 规则命名** —— 输出 `<视频名>-poster.jpg`（内嵌封面为 png 时 `-poster.png`）；目标已存在时询问 `[y]覆盖 / [n]跳过`，默认跳过 |
| 3 | `video_tool` | 复用视频清单与「处理范围」（全部 / 指定序号），先列提取计划表再确认执行；只新增/更新图片，不改原视频（不做撤销） |

---

### 清理

| # | 模块 | 内容 |
|---|---|---|
| 1 | `video_tool` | 去掉 v6.9 遗留的一处重复注释块（区块十二锚点重复），仅注释、不影响功能 |

---

### 模块版本对照表（v6.10）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\ui\ui.ps1` | v7.2 | 787 | ✅ |
| `modules\common\common.ps1` | v1.2 | 218 | ✅ |
| `modules\time_add.ps1` | v5.37 | 1602 | ✅ |
| `modules\time_clear.ps1` | v1.2 | 859 | ✅ |
| `modules\nfo_sync_clean.ps1` | v5.0 | 801 | ✅ |
| `modules\cn_to_arabic.ps1` | v2.1 | 280 | ✅ |
| `modules\ext_lower.ps1` | v2.1 | 273 | ✅ |
| `modules\lnk_replace.ps1` | v2.1 | 401 | ✅ |
| `modules\folder_list.ps1` | v1.2 | 349 | ✅ |
| `modules\video_tool.ps1` | v1.14 | 3083 | ✅ |
| `install.ps1` | v2.4 | 486 | ✅ |
| `tt.ps1` | v4.3 | 268 | ✅ |

---
---

## v6.9 — 2027-01-01

### 一句话概括

视频工具新增「修改封面」功能（把同文件夹同名图片嵌入视频，原视频改名备份）；功能模式调整为 转码 → 合并 → 封面，主菜单第 6 项写明三项功能。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | `video_tool` | **功能模式新增 `[3]修改封面`** —— 把同文件夹同名图片嵌入视频作为封面（替换已有的封面流）；图片支持 jpg / jpeg / png / gif / bmp / webp，同名图片按扩展名优先级取第一个，也可按 `[s]` 输入编号选本文件夹其他图片 |
| 2 | `video_tool` | **封面安全** —— 原视频改名备份为 `原名-原封面视频.ext`（备份已存在则跳过）；ffmpeg 合成失败时删掉残缺新文件并恢复原文件名；`-原封面视频` 备份加入扫描排除，不会被当作素材再次处理 |
| 3 | `video_tool` | 封面流程复用现有视频清单与「处理范围」（全部 / 指定序号），逐个视频确认封面后再列计划表确认执行；不做撤销（备份即回退手段） |

---

### 变更

| # | 模块 | 内容 |
|---|---|---|
| 1 | `tt.ps1` 主菜单 | 第 6 项文字改为「视频 转码/合并/改封面 工具（支持无损快速合并）」 |
| 2 | `video_tool` | 功能模式菜单调整为 `[1]转码工具` `[2]合并工具` `[3]修改封面`（转码最常用排第一），主界面标题与说明行同步 |
| 3 | 文档 | README 菜单示例 / 功能表 / 依赖说明同步三项功能 |

---

### 模块版本对照表（v6.9）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\ui\ui.ps1` | v7.2 | 787 | ✅ |
| `modules\common\common.ps1` | v1.2 | 218 | ✅ |
| `modules\time_add.ps1` | v5.37 | 1602 | ✅ |
| `modules\time_clear.ps1` | v1.2 | 859 | ✅ |
| `modules\nfo_sync_clean.ps1` | v5.0 | 801 | ✅ |
| `modules\cn_to_arabic.ps1` | v2.1 | 280 | ✅ |
| `modules\ext_lower.ps1` | v2.1 | 273 | ✅ |
| `modules\lnk_replace.ps1` | v2.1 | 401 | ✅ |
| `modules\folder_list.ps1` | v1.2 | 349 | ✅ |
| `modules\video_tool.ps1` | v1.13 | 2883 | ✅ |
| `install.ps1` | v2.4 | 486 | ✅ |
| `tt.ps1` | v4.3 | 268 | ✅ |

---
---

## v6.8 — 2026-12-08

### 一句话概括

编码方式菜单会说明本机显卡型号、推荐哪条硬件编码路径、哪些方式因硬件不适用被隐藏；三档质量参数统一到同一基点 ICQ 19 ≈ NVENC cq 25 ≈ CRF 19。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | `video_tool` | **编码方式菜单显示硬件信息** —— 列出本机显卡型号（多卡按 NVIDIA → Intel → AMD 排序，太长显示「主显卡 等 N 块」），并按可用性给出推荐：`[n]NVENC` 或 `[i]ICQ` |
| 2 | `video_tool` | **被隐藏的选项说明** —— NVENC / QSV 不可用时明确提示原因（如「本机未检测到可用的 QSV（Intel 核显），ICQ / CBR 已隐藏」），不再让用户以为功能缺失 |
| 3 | `video_tool` | **CPU 编码速度提醒** —— 菜单注明 CRF 画质好但慢（约 0.2~0.5x），无硬件编码时才建议 |
| 4 | `video_tool` | **显卡型号识别** —— CIM（`Win32_VideoController`）优先，失败时降级读注册表 `DriverDesc`；过滤虚拟显示器 / 远程桌面适配器（MuMu、Microsoft Remote Display 等） |
| 5 | `video_tool` | **首屏显示本机显卡** —— 主界面与 ffmpeg / ffprobe / QSV / NVENC 并列显示显卡型号，便于对照硬件编码可用性 |

---

### 优化

| # | 模块 | 内容 |
|---|---|---|
| 1 | `video_tool` | **质量基点统一** —— 三处输入提示（NVENC cq / ICQ / CRF）与编码方式菜单都标注换算关系 `ICQ 19 ≈ NVENC cq 25 ≈ CRF 19` |
| 2 | `video_tool` | **默认值按基点调整** —— `icq` 21 → 19、`nvencCq` 28 → 25、`crf` 22 → 19；已有配置文件里保存的值不受影响 |
| 3 | `video_tool` | 主界面说明行「QSV 硬件优先」改为「NVENC / QSV 优先」，文件头注释同步 |
| 4 | `README` | 功能表与亮点说明补齐 NVENC / QSV 并列描述 |

---

### 已知限制（v6.8 · QSV ICQ 参数调优实测）

在 ffmpeg 9.0 + Intel Arc 140T 上做过一轮参数对比（1080p30 带噪点源，ICQ 19）：

| 尝试 | 实测结果 |
|---|---|
| `-extbrc 1 -look_ahead_depth 40` | 输出与基准字节级相同，参数被静默忽略 |
| `-mbbrc 1 -p_strategy 2` | 编码器直接报错退出 |
| `-scenario archive` | 同样被忽略 |
| `-preset` medium → 7（最慢） | SSIM 0.9350 → 0.9389，体积 7826 KB → 13045 KB（+67%） |
| `-hwaccel qsv` 硬件解码（1080p） | 1.87s → 1.35s（快 28%），画质不变 |
| `-hwaccel qsv` 硬件解码（4K） | 2.47s → 3.14s（反而慢 27%，核显解 4K 不如 CPU 软解） |

结论：

- 想提升画质，最直接的是降低 ICQ 数值（如 17~18），参数微调的收益很小、代价大；
- 硬件解码只在 1080p 上有收益，4K 负优化，按分辨率分支不值得做；
- 因此 QSV ICQ 路径保持 `-global_quality` + `-preset` 不变；
- 以上数据来自核显环境，NVIDIA 显卡上的 NVENC 规律可能不同。

---

### 模块版本对照表（v6.8）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\ui\ui.ps1` | v7.2 | 787 | ✅ |
| `modules\common\common.ps1` | v1.2 | 218 | ✅ |
| `modules\time_add.ps1` | v5.37 | 1602 | ✅ |
| `modules\time_clear.ps1` | v1.2 | 859 | ✅ |
| `modules\nfo_sync_clean.ps1` | v5.0 | 801 | ✅ |
| `modules\cn_to_arabic.ps1` | v2.1 | 280 | ✅ |
| `modules\ext_lower.ps1` | v2.1 | 273 | ✅ |
| `modules\lnk_replace.ps1` | v2.1 | 401 | ✅ |
| `modules\folder_list.ps1` | v1.2 | 349 | ✅ |
| `modules\video_tool.ps1` | v1.12 | 2621 | ✅ |
| `install.ps1` | v2.4 | 486 | ✅ |
| `tt.ps1` | v4.3 | 268 | ✅ |

---
---

## v6.7 — 2026-12-08

### 一句话概括

新增「文件夹列表导出」小工具，补上 NVENC 显卡编码（GTX 10 系以上）与 winget 一键安装 FFmpeg；HEVC 输出统一加 `hvc1` 标记。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | `folder_list` | **文件夹列表导出**（`[0]` 其他小工具集合第 4 项）—— 把当前文件夹的文件名 / 文件夹名写入 `list.txt`：首行文件夹名 + 50 个 `=` 分隔线，文件夹名以 `\` 结尾，文件在前、文件夹在后并按自然排序；默认仅当前文件夹，可选递归并指定层级（默认无限）；跳过隐藏 / 系统文件与自身产物；已有 `list.txt` 时改用 `list_时间.txt`，绝不覆盖；UTF-8 BOM + CRLF，写入后可撤销 |
| 2 | `video_tool` | **NVENC 显卡编码**（NVIDIA GTX 10 系以上）—— 对 `hevc_nvenc` / `h264_nvenc` 先真实试编码，通过才在编码方式菜单出现 `[n]NVENC 质量（cq）`；参数为 `-rc vbr -cq N -b:v 0`、`-preset p4 -tune hq`、`-rc-lookahead 20 -spatial-aq 1 -aq-strength 8`；检测结果同样缓存进 `config.env` |
| 3 | `install.ps1` / `video_tool` | **winget 一键安装 FFmpeg** —— 环境管理主菜单新增 `[3]`，菜单 6 缺 ffmpeg 时新增 `[w]`；直接执行 `winget install --id Gyan.FFmpeg -e --accept-source-agreements --accept-package-agreements`（含 ffmpeg + ffprobe），装完自动刷新当前会话 PATH 并重新检测 |
| 4 | `common` | 新增 `Install-FfmpegWithWinget`，由 `install.ps1` 与 `video_tool` 共用 |

---

### 优化

| # | 模块 | 内容 |
|---|---|---|
| 1 | `video_tool` | HEVC 输出统一加 `-tag:v hvc1`（Apple / QuickTime 不认默认的 `hev1`）；转码路径加 `-map_metadata 0`，保留拍摄时间等元数据 |
| 2 | `video_tool` | 编码方式菜单按本机实际能力生成：NVENC / QSV 可用才列出，两者都不可用时才自动落 CPU CRF |
| 3 | `video_tool` | 新增配置项 `nvencCq`（默认 28 ≈ x265 CRF 22，范围 19~35，越界回退并告警）；旧配置缺该字段时自动补默认值 |
| 4 | `install.ps1` | 下载指引里的 winget 一项改为「回主菜单选 [3]」，与实际菜单对齐 |
| 5 | `folder_list` | 递归层级可选 1/2/3…，统计行显示「范围：递归 N 层 / 仅当前文件夹」 |

---

### 已知限制（v6.7）

| 场景 | 说明 |
|---|---|
| NVENC 编码体积 | 同画质下比 `libx265` 大约 20%~40%，是用体积换速度；只适合上传 / 移动端回看，存档不建议 |
| NVENC 解码 | 只做硬件编码，未加 `-hwaccel cuda` 解码加速（涉及滤镜链与像素格式，留待后续） |
| 音频策略 | 保持「源音频是 AAC 就 copy，其余转 AAC」，不强制重编码；需要统一 128k 请自行改用其他工具 |
| 一键按上次 + ICQ | 配置记忆的是 `icq` 但本机 QSV 不可用时，会落到 `libx265`，其 `-global_quality` 被 FFmpeg 忽略、实际按默认 CRF 编码；此时请改选 `[c]CRF` 或 NVENC |

---

### 模块版本对照表（v6.7）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\ui\ui.ps1` | v7.2 | 787 | ✅ |
| `modules\common\common.ps1` | v1.2 | 218 | ✅ |
| `modules\time_add.ps1` | v5.37 | 1602 | ✅ |
| `modules\time_clear.ps1` | v1.2 | 859 | ✅ |
| `modules\nfo_sync_clean.ps1` | v5.0 | 801 | ✅ |
| `modules\cn_to_arabic.ps1` | v2.1 | 280 | ✅ |
| `modules\ext_lower.ps1` | v2.1 | 273 | ✅ |
| `modules\lnk_replace.ps1` | v2.1 | 401 | ✅ |
| `modules\folder_list.ps1` | v1.2 | 349 | ✅ |
| `modules\video_tool.ps1` | v1.11 | 2555 | ✅ |
| `install.ps1` | v2.4 | 486 | ✅ |
| `tt.ps1` | v4.3 | 268 | ✅ |

---
---

## v6.6 — 2026-12-07

### 一句话概括

`nfo_sync_clean` 增加 NFO 同步的递归开关与「需修改列表」（按文件夹分组、前 5 组、超 5 组生成清单 txt），孤立清理保持仅当前文件夹；同时修复 SMB/长路径下的路径与备份问题、`&amp;` 误判，主菜单显示整体版本号。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | 主菜单 | 标题行显示整体版本号（从 `CHANGELOG.md` 第一条 `## vX.Y.Z` 读取，单一来源） |
| 2 | `nfo_sync_clean` | NFO 同步支持递归子文件夹（默认关、不记忆，仅 NFO 同步询问；孤立清理固定仅当前文件夹） |
| 3 | `nfo_sync_clean` | 递归时按文件夹分组配对，孤立判定不跨文件夹 |
| 4 | `nfo_sync_clean` | 「需修改列表」：按文件夹分组（序号 / 视频文件 / 当前title），问题最多的文件夹排组1；前 5 组直接显示，超过 5 组生成 `nfo_pending_*.txt` 并提示核对 |
| 5 | `nfo_sync_clean` | 统计行「共 X 组配对（Y 组文件夹），其中 Z 组需处理（W 组文件夹）」，屏幕与 txt 一致 |
| 6 | `nfo_sync_clean` | 孤立清理前检测「文件夹内无视频」并警示确认，防止误选图包/素材目录误删 |

### 修复

| # | 模块 | 内容 |
|---|---|---|
| 1 | `nfo_sync_clean` / `time_add` / `time_clear` / `top_finder` / `tt.ps1` | 统一用 `$PWD.ProviderPath` 替代 `$PWD.Path`，修复 SMB/UNC 下路径带 `Microsoft.PowerShell.Core\FileSystem::` 前缀导致 txt 写出失败 |
| 2 | `nfo_sync_clean` / `time_add` / `time_clear` | 读取 nfo `<title>` / `<sorttitle>` 后做 XML 反解码，修复 `&amp;` 被误判为不一致、反复重写 |
| 3 | `nfo_sync_clean` | nfo 备份/还原改用 `File.Copy`；标准 `.bak` 名写不进去时回退为「原名减末尾 10 字符 + .nfo.bak」；备份失败明确提示并跳过写入 |
| 4 | `nfo_sync_clean` | 备份/还原支持 `\\?\` 长路径前缀（本地与 UNC） |

### 优化

| # | 模块 | 内容 |
|---|---|---|
| 1 | `nfo_sync_clean` | 全部一致时不再弹出处理方式菜单，直接提示返回 |
| 2 | `nfo_sync_clean` | 去掉「全覆盖重写」选项；执行时一致项静默跳过，结果表只列实际修改/失败项 |
| 3 | `nfo_sync_clean` | 递归进度按文件夹打印，确保最后一个文件夹（即使无视频）也能显示到 n/n；单文件夹不显示文件夹进度 |
| 4 | `nfo_sync_clean` | 孤立清理固定仅当前文件夹；菜单文案缩短避免折行 |
| 5 | 全部模块 | 面向用户的「目录」统一为「文件夹」（处理文件夹 / 当前文件夹 / 子文件夹 / 扫描根文件夹 / 输出文件夹） |

---

### 模块版本对照表（v6.6）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\ui\ui.ps1` | v7.2 | 787 | ✅ |
| `modules\common\common.ps1` | v1.0 | 150 | ✅ |
| `modules\time_add.ps1` | v5.37 | 1602 | ✅ |
| `modules\time_clear.ps1` | v1.2 | 859 | ✅ |
| `modules\nfo_sync_clean.ps1` | v5.0 | 801 | ✅ |
| `modules\cn_to_arabic.ps1` | v2.1 | 280 | ✅ |
| `modules\ext_lower.ps1` | v2.1 | 273 | ✅ |
| `modules\lnk_replace.ps1` | v2.1 | 401 | ✅ |

---
## v6.5.1 — 2026-12-06

### 一句话概括

撤销确认菜单改为「无默认」：回车无效，必须显式按 `[u]` 撤销或 `[q/Esc]` 退出，防止惯性回车误撤销。

---

### 修复

| # | 模块 | 内容 |
|---|---|---|
| 1 | `ui` | `Select-Horizontal` 新增 `-RequireExplicit` 开关：不设默认选中、回车与左右键不响应，仅字母直达 / `q` / `Esc` 生效；启用时自动提示「请按 [u] 撤销或 [q/Esc] 退出，回车无效」 |
| 2 | `time_add` / `time_clear` / `cn_to_arabic` / `ext_lower` / `lnk_replace` / `nfo_sync_clean` | 撤销菜单启用 `RequireExplicit`，必须显式选择；其他菜单行为不变 |

---

### 模块版本对照表（v6.5.1）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\ui\ui.ps1` | v7.2 | 787 | ✅ |
| `modules\time_add.ps1` | v5.37 | 1602 | ✅ |
| `modules\time_clear.ps1` | v1.2 | 859 | ✅ |
| `modules\nfo_sync_clean.ps1` | v5.2 | 531 | ✅ |
| `modules\cn_to_arabic.ps1` | v2.1 | 280 | ✅ |
| `modules\ext_lower.ps1` | v2.1 | 273 | ✅ |
| `modules\lnk_replace.ps1` | v2.1 | 401 | ✅ |

---

## v6.5 — 2026-12-06

### 一句话概括

转码预览新增码率列，并在二次确认界面显示完整参数表，方便挑出高码率文件进行压缩。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | `video_tool` | **转码预览码率列** —— 平均码率（文件大小 ÷ 时长），≥1 Mbps 显示 1 位小数 Mbps、低于 1 Mbps 显示 kbps；合计行显示平均码率。合并预览不显示 |
| 2 | `video_tool` | **二次确认完整参数表** —— 输入序号后的确认界面不再只列文件名，改为显示完整参数（序号 / 文件名 / 时长 / 分辨率 / 帧率 / 编码 / 码率 / 大小 + 合计），转码带码率、合并不带 |
| 3 | `video_tool` | **去掉「（并行）」提示** —— 双任务并行转码时不再显示「（并行）」后缀，大文件「（独占）」保留 |

---

### 模块版本对照表（v6.5）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\video_tool.ps1` | v1.10 | 2453 | ✅ |

---

## v6.4.2 — 2026-11-29

### 一句话概括

修复孤立文件清理漏判「名字像附属图、实际无主」的图片 / nfo 的问题；孤立判定统一到公共函数。

---

### 修复

| # | 模块 | 内容 |
|---|---|---|
| 1 | `nfo_sync_clean` | 孤立图片判定：带连字符的 `AAA-poster.jpg` 只有前缀 `AAA` 是某个视频 base 才算配套；否则（如「视频名 视角 08m17s-poster.jpg」这类名字像附属图、实际无主的文件）按孤立处理 |
| 2 | `common` | 新增 `Test-ArtBaseNameLinkedToVideo` 统一判定：同名视频 / 前缀对应视频 → 配套；无连字符 `poster` / `movie` 等 → 保护；其余 → 孤立 |
| 3 | `time_add` / `time_clear` | 孤立 nfo / 图片检测同步改用统一判定，与 `nfo_sync_clean` 口径一致 |

---

### 模块版本对照表（v6.4.2）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\common\common.ps1` | v1.1 | 150 | ✅ |
| `modules\nfo_sync_clean.ps1` | v5.1 | 531 | ✅ |
| `modules\time_add.ps1` | v5.36 | 1602 | ✅ |
| `modules\time_clear.ps1` | v1.1 | 859 | ✅ |

---

## v6.4.1 — 2026-11-11

### 一句话概括

修复视频处理清单只显示前 25 个、后面的文件看不到也无法选的问题。

---

### 修复

| # | 模块 | 内容 |
|---|---|---|
| 1 | `video_tool` | **清单不截断** —— 原实现只显示前 25 个并提示「还有 N 个未显示」，后面的文件看不到、无法判断序号；改为全部列出，序号选择照旧 |

---

### 模块版本对照表（v6.4.1）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\video_tool.ps1` | v1.9 | 2423 | ✅ |

---
## v6.4 — 2026-11-11

### 一句话概括

抽取 common/ui 公共库、统一编码规范、修复 top_finder 在 PowerShell 5.1 下的中文乱码；无功能行为变化。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | `common` | **新建 `modules\common\common.ps1`** —— 业务公共逻辑：视频/附属文件扩展名、词干白名单、`Test-ArtBaseName`、`Get-NfoEncoding`、`Format-SafeXmlTitle` |
| 2 | `ui` | **公共显示函数** —— `Get-DisplayWidth`、`PadTo`、`Show-MenuTitle` 由各模块迁入 `ui.ps1` 统一提供 |

---

### 变更

| # | 内容 | 说明 |
|---|---|---|
| 1 | 白名单统一 | `time_add` / `time_clear` / `nfo_sync_clean` / `nfo_export` 删除本地白名单与 `Test-ArtBaseName`，统一 dot-source `common.ps1` |
| 2 | 显示函数统一 | 7 个模块删除重复 `Get-DisplayWidth`，5 个删除 `PadTo`，2 个删除 `Show-MenuTitle` |
| 3 | 编码修复 | `top_finder.ps1` 补 UTF-8 BOM，修复 PowerShell 5.1 下中文乱码 |
| 4 | 编码规范 | `.md` / `.txt` 含中文统一 UTF-8 带 BOM + CRLF；`UI规范.md` 混合换行修正；`.bat` 保持无 BOM |
| 5 | 目录结构 | `modules\` 一级只保留业务工具脚本，公共库进 `common\` / `ui\` |
| 6 | 文档 | `roadmap.md` 移出仓库，改为本地维护（`.gitignore` 忽略） |

---

### 模块版本对照表（v6.4）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\common\common.ps1` | v1.0 | 120 | ✅ |
| `modules\ui\ui.ps1` | v7.1 | 778 | ✅ |
| `modules\time_add.ps1` | v5.35 | 1606 | ✅ |
| `modules\time_clear.ps1` | v1.0 | 861 | ✅ |
| `modules\nfo_sync_clean.ps1` | v5.0 | 531 | ✅ |
| `modules\nfo_export.ps1` | v3.0 | 469 | ✅ |
| `modules\top_finder.ps1` | v22.6 | 1505 | ✅ |
| `modules\video_tool.ps1` | v1.8 | 2426 | ✅ |
| `modules\cn_to_arabic.ps1` | v2.0 | 280 | ✅ |
| `modules\ext_lower.ps1` | v2.0 | 273 | ✅ |
| `modules\lnk_replace.ps1` | v2.0 | 401 | ✅ |

---
## v6.3 — 2026-11-10

### 一句话概括

转码调度改为任务池：短边 ≤1500 双槽滚动补位，仅 4K 独占，输出顺序稳定。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | `video_tool` | **任务池调度** —— 短边 ≤1500（1080p、2K 1440p）的文件双槽滚动补位，完成一个立即补下一个；仅 4K 独占运行 |
| 2 | `video_tool` | **有限插队** —— 队首为大文件时，当前两个小任务跑完即让大文件独占，不再补位新小文件，避免大文件被饿死 |

---

### 变更

| # | 内容 | 说明 |
|---|---|---|
| 1 | 输出清单 | 按原输入序号排序，不按完成顺序 |
| 2 | 并发进度 | 运行中的任务继续用 `-progress` 汇总显示，补位后自动刷新 |
| 3 | 暂停提示 | 转码 / 合并开始时明确显示「可按 p 暂停 / 继续」，不再只在 ffmpeg 输出里一闪而过 |
| 4 | 并行阈值 | 短边 ≤1500（1080p、2K 1440p）双开，仅 4K 独占；1088×1920 不再被误判为大文件 |

---

### 模块版本对照表（v6.3）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\video_tool.ps1` | v1.8 | 2449 | ✅ |

---

## v6.2 — 2026-11-10

### 一句话概括

菜单 3 升级为「Emby nfo 同步与孤立文件清理」，补齐孤立图片清理。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | `nfo_sync_clean` | **孤立图片清理** —— 无同名视频的 jpg / jpeg / png / webp，白名单口径与 `time_clear` 一致，默认跳过，删除前 `.bak`，清理后可撤销 |
| 2 | `nfo_sync_clean` | **功能拆分** —— 菜单 3 拆成 [1] NFO 同步 / [2] 孤立文件清理 |
| 3 | `video_tool` | **转码帧率** —— 可选保持原帧率（默认）或自定义 1~120 fps；自定义时输出加 `-r` |
| 4 | `video_tool` | **合并帧率提示** —— 帧率不同导致不兼容时，明确提示“无损拼接可能音画不同步，已改用有损统一帧率” |

---

### 变更

| # | 内容 | 说明 |
|---|---|---|
| 1 | 菜单 3 名称 | `NFO同步` → `Emby nfo同步与孤立文件清理` |
| 2 | 文件改名 | `modules\nfo_title.ps1` → `modules\nfo_sync_clean.ps1` |

---

### 模块版本对照表（v6.2）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `modules\nfo_sync_clean.ps1` | v5.0 | 593 | ✅ |
| `modules\video_tool.ps1` | v1.6 | 2410 | ✅ |

---

## v6.1.1 — 2026-11-09

### 一句话概括

视频工具补齐暂停 / 继续、小文件并发转码、并发进度与「一键按上次」；环境检测结果缓存，下载 zip 后脚本自动解锁。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 10 | `video_tool` | **暂停 / 继续** —— 转码或有损合并时按 `p` 挂起 ffmpeg，再按 `p` 恢复；挂起只冻结进程，输出文件不会损坏 |
| 11 | 环境 | **脚本解锁** —— `install.bat` 解锁 `install.ps1`；`install.ps1` 全量解锁；`tt.bat` 探针解锁 `tt.ps1`；`tt.ps1` 探针解锁 `modules` |
| 12 | `video_tool` | **小文件并发转码** —— 短边 ≤1080 的文件两两并行，2K/4K 逐个串行；并发时按 `p` 同时暂停 / 恢复全部任务 |
| 13 | `video_tool` | **一键按上次** —— 转码编码菜单默认「一键按上次」，沿用上次编码参数与输出位置，跳过确认直接开始 |
| 14 | 环境 | **QSV 检测缓存** —— 检测结果写入 `config.env`，7 天内且 ffmpeg 路径 / 版本未变时直接复用，打开工具不再卡 1~2 秒 |
| 15 | `video_tool` | **并发进度显示** —— 并发转码用 `-progress` 文件解析各任务的百分比与倍速，单行汇总刷新 |

---

### 修复

| # | 模块 | 问题 | 修法 |
|---|---|---|---|
| 5 | `video_tool` | 合并输出名里时长与拼接名粘连（如 `合并_第二段07m21s`） | 拼接名与时长之间补一个空格；拼接名为空（全部是纯时长名）时不补，避免前导空格 |
| 6 | `video_tool` | 转码到子文件夹 / 源文件夹时，输出文件名末尾被截掉（如 `00m20s` 变成 `00m2`） | `New-OutputPath` 移除 30 字符截断，转码完整保留原名；合并名仍走 `New-MergeOutputName` 的独立长度预算 |

---

### 变更

| # | 内容 | 说明 |
|---|---|---|
| 10 | 合并命名 | `合并_<N>段合并 <各段原名（去时长标记，用 + 连接）> <合并时长>`；清理后为空的段用「第N段」占位，全空则只写 `<N>段合并` + 时长 |
| 11 | 转码输出名 | `New-OutputPath` 不再按 30 字符截断，完整保留原名 |
| 12 | 下载指引 | ffprobe / ffmpeg 下载地址改为 GitHub 构建（BtbN/FFmpeg-Builds），gyan.dev 降为备选 |
| 13 | `tools` 说明 | `把 ffprobe.exe 放这里.txt` 更名为 `放置说明.txt`，补充菜单 6 需要 ffmpeg.exe |
| 14 | 安装器 | `install.ps1` v2.3 增加 ffmpeg 检测与提示，ffprobe 提示补充菜单 6 |

---

### 模块版本对照表（v6.1.1）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `tt.ps1` | v4.2 | 248 | ✅ |
| `install.ps1` | v2.3 | 414 | ✅ |
| `modules\ui\ui.ps1` | v7.0 | 702 | ✅ |
| `modules\video_tool.ps1` | v1.5 | 2371 | ✅ |

---

## v6.1 — 2026-11-05

### 一句话概括

新增视频合并 / 转码工具（最终落在菜单 6）：无损合并、有损重编码合并、多文件批量转码，共用一套 QSV / CPU 编码参数。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | `video_tool` | **无损合并** —— concat demuxer + `-c copy`；合并前逐项比对编码 / 分辨率 / 像素格式 / Profile / 帧率 / 音轨参数，避免 `-c copy` 在参数不一致时静默产出坏文件 |
| 2 | `video_tool` | **有损重编码合并** —— concat 滤镜统一帧率与分辨率（等比缩放 + 补黑边），缺音轨片段自动补静音 |
| 3 | `video_tool` | **GPU 优先** —— 启动时对 `hevc_qsv` / `h264_qsv` 做真实试编码，通过才提供 ICQ / CBR；不可用自动落到 CPU CRF |
| 4 | `video_tool` | **配置文件** —— `modules\video_tool.config.json` 记忆编码格式 / 编码方式 / 数值；非法字段回退内置默认并提示 |
| 5 | `video_tool` | **结果自检** —— 合并后用 ffprobe 复核时长，失败自动删除残缺文件并提示改走有损 |
| 6 | 文档 | README 同步菜单 6；`.gitignore` 排除本地配置文件 |
| 7 | `video_tool` | **视频转码** —— 逐个文件按合并同一套预设重编码，保持原分辨率 / 帧率；音频为 AAC 时复制、其余转 AAC；输出可选「转码成果」子文件夹或源文件夹 |
| 8 | `video_tool` | **配置分段** —— `merge` / `transcode` 各自记忆编码偏好与 `outputMode`；老配置缺 `transcode` 段时自动继承 `merge` |
| 9 | `video_tool` | **处理范围** —— 扫描后可选「全部」或「指定序号」（`1-3,5`）；合并按输入顺序拼接并在执行前列出确认，转码共用同一选择 |

---

### 变更

| # | 内容 | 说明 |
|---|---|---|
| 1 | `tt.ps1` 主菜单 | 新增视频合并 / 转码菜单项（初版为第 9 项，v4.1 重排后定为第 6 项） |
| 2 | 环境依赖 | 菜单 6 同时需要 `ffmpeg.exe`（其余模块仍只需 ffprobe） |
| 3 | `video_tool` 菜单 6 | 二级菜单两项均已实现：视频合并、视频转码 |
| 4 | 输出命名 | 合并名为 `合并_各段原名（去时长标记，用 + 连接）+合并时长`，超长截断但保留时长；转码按输出位置为 `原名_转码` 或保留原名；撞名自动 `_2` |
| 5 | 输出位置 | 转码新增「转码成果子文件夹 / 源文件夹」二选一，默认子文件夹，选择记入配置 |
| 6 | 完成后展示 | 移除「后续操作选项」菜单，完成后直接显示输出目录、输出清单与完整路径 |
| 7 | 合并顺序 | 由固定自然排序改为按「处理范围」输入的序号顺序拼接，选完会再列一遍让用户确认 |
| 8 | `tt.ps1` 主菜单 | 1~5 不变；视频工具提到 6；原 6/7/8 收进 `[0] 其他小工具集合`，子菜单跑完一个工具回主菜单 |
| 9 | `ui.ps1` Arrow-Menu | 保留调用方数字标签（支持 `[0]`），数字键先匹配标签再回退 1~9 位置 |

---

### 修复

| # | 模块 | 问题 | 修法 |
|---|---|---|---|
| 1 | `video_tool` | **UNC 工作目录下整批文件被判「读取失败」，但 ffprobe 实际退出码为 0** | 根因是 PowerShell 的原生 stdout 捕获在该场景下丢数据（stderr 为空、stdout 为空）。探测改为 `ProcessStartInfo` 显式重定向 + UTF-8 解码，并把子进程工作目录固定到 ffprobe 所在目录，彻底绕开 UNC CWD 与原生捕获 |
| 2 | `video_tool` | SMB（UNC）路径下 ffprobe 偶发读不到文件 | 探测按「原样 → `\\?\UNC\` → 映射盘」逐个尝试；全部失败再等 250ms 重试一次；失败时显示 ffprobe 的 stderr 摘要。探测成功的路径形式会沿用到合并 / 转码阶段 |
| 3 | `video_tool` | 配置文件里数值被写成 `21.0` 这种浮点形式 | 回车采用默认值时按整数返回，JSON 保持 `21` |
| 4 | `video_tool` | 批量转码时控制台被 `Non-monotonic DTS` / `Duplicated SDTP atom` 等无害警告刷屏 | ffmpeg 日志级别统一为 `error`（进度仍由 `-stats` 输出），并补 `-nostdin`，防止批量运行时 ffmpeg 读取键盘输入 |

---

### 已知限制（视频合并 / 转码）

| 场景 | 结论 |
|---|---|
| 只处理当前文件夹 | 不递归，避免误拼子文件夹素材 |
| 重编码固定 8-bit | 10-bit / HDR 素材会被压到 8-bit SDR（CPU 用 yuv420p，QSV 用 nv12） |
| 无损合并参数不一致 | 脚本已前置拦截并默认改走有损；用户坚持尝试时仍可能失败，失败后自动清理残缺文件 |
| 转码不缩放 | 保持原分辨率与帧率，只换编码 / 质量；需要统一规格请用合并的有损模式 |
| 产物排除 | 以 `合并_` 开头或 `_转码` 结尾的素材会被当成历史产物跳过，需要时请先改名 |

---

### 模块版本对照表（v6.1）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `tt.ps1` | v4.1 | 237 | ✅ |
| `modules\ui\ui.ps1` | v7.0 | 702 | ✅ |
| `modules\video_tool.ps1` | v1.1 | 1947 | ✅ |


---

## v6.0 — 2026-11-05

### 一句话概括

界面全面统一（配色 / 菜单 / 空行 / 缩进 / 退出语义）、nfo 写入安全加固、
跨脚本数据契约修复，并把 maxm 从「能用」推到「可长期依赖」。

---

### 新增

| # | 模块 | 内容 |
|---|---|---|
| 1 | 文档 | **UI规范.md** —— 全项目界面规范：配色表、菜单选型、空行缩进、R1/R2/R3 默认项规则、提交前自查清单 |
| 2 | `top_finder` | **`-DumpAll`** —— 导出全量视频数据集 CSV（不做筛选截断），列名与 `nfo_export` 对齐，可直接回灌分析 |
| 3 | `top_finder` | **`-Top 0`** —— 输出全部结果，不再受条数限制 |
| 4 | `top_finder` | **截断提示** —— 发生截断时明确告知「符合条件 X 条，已按 -Top N 截断输出」 |
| 5 | `top_finder` | **空结果漏斗诊断** —— 结果为空时列出各环节排除数量与对应阈值，指出哪一刀砍狠了 |
| 6 | `top_finder` | **参数隐含说明** —— 按 B/R/D 排序或 `-DumpAll` 时自动开启元数据，控制台补一句原因说明 |
| 7 | `time_clear` | **合并版** —— 4 个脚本（begin/end/auto/remove）合并为单一入口，并补上从未实现的「结尾」模式 |
| 8 | `ext_lower` | **递归开关** —— 可选递归扫描子文件夹（默认仅当前目录） |
| 9 | `ext_lower` | **撤销** —— 恢复扩展名的原始大小写（改名后原始大小写信息即丢失，撤销是唯一还原手段） |
| 10 | `nfo_title` / `nfo_export` / `ext_lower` / `cn_to_arabic` | **冲突检测** —— 目标名已存在时标 `[冲突]` 并跳过，不再让 `Rename-Item` 中途抛错、留下半改状态 |
| 11 | 环境 | **`install.ps1`** —— 把 PATH 管理逻辑从 `install.bat` 抽出，新增 ffprobe 检测与 `tools\` 目录支持 |
| 12 | 环境 | **`tools\` 目录** —— 放入 `ffprobe.exe` 即可自动配 PATH；避免把 80~120 MB 的 GPL 二进制放进仓库 |
| 13 | `lnk_replace` | **完整改造** —— 修复空前缀会毁掉所有快捷方式的 bug、新增撤销与目标存在性检查、界面统一 |

---

### 修复

| # | 模块 | 问题 | 根因 / 修法 |
|---|---|---|---|
| 1 | `nfo_export` | `param()` 失效，启动报两条红字 | `param()` 写在函数定义之后被当成命令执行；移到脚本最前 |
| 2 | `nfo_export` | GBK 的 nfo 读成乱码 | `ReadAllText` 不指定编码；改为字节读取 + BOM/严格UTF-8/GB18030 探测 |
| 3 | `nfo_export` | 剧集 nfo 名称校验恒为「不一致」 | 只认 `$xml.movie.title`；改为 movie / episodedetails / tvshow 依次探测 |
| 4 | `nfo_export` | BOM 导致 `LoadXml` 全部失败 | 字节解码后残留 U+FEFF；解码后 `TrimStart([char]0xFEFF)` |
| 5 | `nfo_title` | GBK / UTF-16 的 nfo 被整份写坏 | 无条件按 UTF-8 读写；改为编码探测后按原编码回写 |
| 6 | `nfo_title` | 文件名含 `& < > $` 时写出非法 XML | 标题未转义；改为 `SecurityElement::Escape` + `$` 转义 |
| 7 | `nfo_title` | `movie.nfo` / `poster.nfo` 被误判为孤立文件并删除 | 白名单只认连字符形式；改为共用 `Test-ArtBaseName` 词干白名单 |
| 8 | `cn_to_arabic` | `第十一集` 被改成 `第01十01集` | `.Replace()` 是全串替换，先匹配「一」把后面的「十一」拆坏；改为按位置重建字符串 |
| 9 | `cn_to_arabic` | `第一百集` 被改成 `第01百集` | 同上，且「百」不在字符类；扩到 `[一二三四五六七八九十百千]` 并整体跳过不支持组合 |
| 10 | `ext_lower` | 每个文件都被误判为冲突 | Windows 不区分大小写，`Test-Path('a.mp4')` 在仅有 `A.MP4` 时也返回 True；先判断「是否纯大小写改名」 |
| 11 | `top_finder` | CSV 菜单 2 永远显示 0 条 | 读 `HasVideo`/`Consistent`，而 `nfo_export` 早已改为「NFO内文件名校验」；改读新列名并兼容旧列 |
| 12 | `top_finder` | CSV 注入后 R 模式排序失效 | 读 `宽`/`高` 列，而实际只有「分辨率」列（`1920x1080`）；改为从该列解析 |
| 13 | `top_finder` | 路径含 `[ ]` 时检测不到 CSV | `-Path` 把方括号当通配符；改用 `-LiteralPath`（检测与 `Import-Csv` 两处） |
| 14 | `top_finder` | B 模式 + 码率阈值时 `-Top` 被忽略 | 过滤分支没有截断；改为先过滤、再统一截断 |
| 15 | `top_finder` | S 模式漏斗把「Top 截断」误报成「码率过滤」 | 计算式化简后等于截断数；改为只统计过滤本身造成的损失 |
| 16 | `top_finder` | D 模式跑两遍 ffprobe | v16 起时长已在元数据阶段获取，后置扫描段未删；移除 |
| 17 | `top_finder` | 外部转码时长时间空等 | ffprobe 并发用 `Get-Process ffprobe` 数全机器；改为只统计自己拉起且未退出的进程 |
| 18 | `top_finder` | 非交互模式 Ctrl+C 不清理子进程 | `trap` 写在交互段，非交互模式早于此处 `exit`；提前到 `param` 之后 |
| 19 | `top_finder` | 菜单竖向移动/直达时高亮重叠 | 直达分支直接 `return`，未先移动高亮、未把光标落到菜单下方 |
| 20 | `top_finder` | 窗口缩放后菜单重影 | 缩放后控制台重排，保存的 `$menuTop` 失效；检测尺寸变化→清屏重绘 |
| 21 | `top_finder` | 菜单贴近窗口底部时错行 | 绘制最后一行触发滚动，坐标偏移；改为先预留菜单高度再反推顶部 |
| 22 | `top_finder` | 结束提示重复（自打一行 + `Wait-AnyKey` 默认再打一行） | 合并为 `Wait-AnyKey "提示文本"` |
| 23 | `cn_to_arabic` | 处理文件夹时崩溃「无法将自变量绑定到参数 Path」 | `DirectoryInfo` 没有 `DirectoryName` 属性（只有 `FileInfo` 有），文件夹取到 `$null`；改用 `Split-Path -Parent $item.FullName` |

---

### 变更（会感知到的使用习惯变化）

| # | 内容 | 说明 |
|---|---|---|
| 1 | **菜单全面统一** | 所有子模块采用 `Select-Horizontal`（横向）或 `Arrow-Menu`（竖向），支持 ←→/↑↓、字母数字直达、Enter 确认、Esc 取消 |
| 2 | **`q`/`Esc` 语义统一** | 主菜单=退出程序；子模块**第一屏**=退出该模块（回 tt）；**其余菜单**=返回该模块开头 |
| 3 | **菜单不再设「退出」选项** | 原来单独一行「Q. 返回主菜单」已删除，`q`/`Esc` 直接退出，底部提示行会写明 |
| 4 | **删除类菜单默认「跳过」** | 孤立 nfo/图片清理默认不删，避免误按回车 |
| 5 | **事后菜单默认「撤销」** | 收尾菜单默认落在撤销上，误按回车可退回原始状态 |
| 6 | `top_finder` `-SizeTopCount` 默认值 | 100 → 500（该截断在 ffprobe 之后，加大不增加耗时） |
| 7 | `top_finder` 移除「终止本机所有 ffprobe」 | 该功能会误杀用户正在跑的格式工厂 / QuickSync 转码任务 |
| 8 | `top_finder` 新增 `-DumpAll` 后 | 会隐式开启元数据读取（否则导出的数据集缺码率/分辨率/时长） |
| 9 | **ffprobe 的获取方式** | 推荐放进 `tools\` 目录后运行 `install.bat` 自动配置 PATH；也可继续自行放入系统 PATH |

---

### 模块重命名（v6.0）

为让文件名能自解释，统一规整 6 个子模块名称：

| 原名 | 新名 | 说明 |
|---|---|---|
| `time_clr.ps1` | `time_clear.ps1` | 与 `time_add` 成对，排序时相邻 |
| `nfo.ps1` | `nfo_title.ps1` | 明确是改 `<title>`，而非笼统的「nfo」 |
| `nfo_output.ps1` | `nfo_export.ps1` | 明确是导出 CSV |
| `maxm.ps1` | `top_finder.ps1` | 原名无法看出功能 |
| `rl.ps1` | `lnk_replace.ps1` | 原名无法看出功能 |
| `cn_num2seq.ps1` | `cn_to_arabic.ps1` | 更直观 |

保留不变：`time_add.ps1`、`ext_lower.ps1`（原名已足够清楚）。

**特例：`maxm.ps1` 保留为 3 行转发器**，指向 `top_finder.ps1`。
原因：命令行直接调用需要短名；且「自然语言 → maxm.ps1 参数映射 Prompt 模板.txt」与 AI 生成的命令都以 `maxm.ps1` 开头，保留入口可避免大范围改动。

> 下方「历史版本」章节中的旧名按当时事实保留，仅在各小节标题注明现名。

---


### 已知限制（不打算修复）

| 场景 | 表现 | 结论 |
|---|---|---|
| 窗口高度 < 菜单所需行数 | 重绘时菜单重复/错位 | 物理极限，滚动无法避免 |
| 窗口宽度 < 单行选项宽度 | 选项折行、重绘残留 | 同上 |

仅在窗口被拉到极小时出现，正常尺寸不受影响。

---

### 模块版本对照表（v6.0）

| 模块 | 版本 | 行数 | 状态 |
|---|---|---|---|
| `tt.ps1` | v3.9 | 188 | ✅ |
| `modules\ui\ui.ps1` | v6.9 | 682 | ✅ |
| `modules\ui\ui_colors.ps1` | v3.0 | 158 | ✅ |
| `modules\time_add.ps1` | v5.35 | 1637 | ✅ |
| `modules\time_clear.ps1` | v1.0（合并版） | 914 | ✅ |
| `modules\nfo_title.ps1` | v4.0 | 498 | ✅ |
| `modules\nfo_export.ps1` | v3.0 | 518 | ✅ |
| `modules\top_finder.ps1` | v3.12 | 1505 | ✅ |
| `modules\ext_lower.ps1` | v2.0 | 285 | ✅ |
| `modules\cn_to_arabic.ps1` | v2.0 | 286 | ✅ |
| `modules\lnk_replace.ps1` | v2.0 | 413 | ✅ |
| `install.ps1` | v2.0 | 284 | ✅ |
| `tools\放置说明.txt` | — | — | 放置说明（不含二进制） |

---

## 历史版本（v6.0 之前，按模块记录）

### tt.ps1 — 主菜单

| 版本 | 内容 |
|---|---|
| v2.0 | 选项 1 移除二级子菜单，改为直接调用合并版 `time_add.ps1` |
| v3.0 | 全面升级交互：引入 `ui.ps1`，主菜单从 `Get-SingleKey` 改为箭头导航；ANSI 清屏替代 `cls`（兼容 UNC）；PS7 可用 |
| v3.1 | 梳理 UI 依赖点，明确 `tt.ps1` 与 `ui.ps1` 的职责边界 |
| v3.2 | 配色迁移到 `col_a_` 语义别名 |
| v3.3 | UI 模块迁入 `modules\ui\`，加载路径同步更新 |
| v3.4 | 分割线改由调用方绘制，解决弱线被终端显影重复问题 |
| v3.5 | `arrow_select` 内部不再清屏，调用方负责「清屏→标题→分割线→菜单」顺序 |
| v3.7 | 提示行改用 `-Footer1` 传入，由 UI 内部绘制，解决被覆盖/不显示问题 |
| v3.8 | 恢复处理目录回显，取 `$PWD.ProviderPath` 去掉 `FileSystem::` 前缀，超长路径保头保尾截断 |
| v3.9 | 抽出 `Invoke-Module` 统一封装：8 段样板（约 72 行）合并为 1 函数 + 8 行调用，文件 195→160 行；补异常兜底，子脚本抛错不再导致 tt 崩溃 |

### ui.ps1 — 公共 UI 框架

| 版本 | 内容 |
|---|---|
| v1.0 | 从 Python `ui.py` 移植，集中管理配色/菜单/预览格式化 |
| v2.7 | 根治菜单显示括号与尾部数字问题：传元组被扁平化，内部强制两两合并 |
| v3.0 | 交互升级：↑↓ 循环移动；弃用 ANSI 反显，改用自定义 231/28 配色，解决黑底/蓝底文字消失 |
| v4.0 | 配色重构为「基础色板 `col_c_` + 语义别名 `col_a_`」两层；`sep`/`sep_weak` 改为返回裸线 |
| v4.7 | `arrow_select` 精简为 `Arrow-Menu`，仅接受纯字符串数组、返回索引 |
| v4.9 | `Arrow-Menu` 新增 `-Footer1/-Footer2`，调用方定义提示内容、UI 控制绘制时机 |
| v5.1 | 修复移动光标后回车导致后续输出重叠 |
| v5.2 | 确立「纵向 `Arrow-Menu` + 横向 `Select-Horizontal`」双菜单体系 |
| v5.3 | 修复上下移动时选项文字闪烁（差异更新，仅覆写变更两行） |
| v5.4 | 弃用 ANSI 光标序列，改用 `[Console]::CursorVisible` 原生 API，消除闪烁 |
| v6.1 | 纵向菜单字母/数字双模直达 |
| v6.2 | 横向菜单补全双模直达，与纵向对齐 |
| v6.3 | 修复直达时画面残留上一次高亮位置 |
| v6.4 | 修复 `_Arrow-Menu_Draw` 全量刷新时 `$totalLines` 计算笔误（`$hasF1`→`$hasF2`） |
| v6.5 | 统一原生光标隐藏，修掉 ANSI 混用 |

### ui_colors.ps1 — 配色预览工具

| 版本 | 内容 |
|---|---|
| v2.0 | 适配 `col_c_` 基础色板 + `col_a_` 语义别名架构 |
| v3.0 | 同步 UI 模块迁移至 `modules\ui\`，修正加载路径 |

> 用途：dot-source `ui.ps1` 后逐一输出所有配色函数的实际渲染效果，类似调色盘，供选色与截图参考。

### time_add.ps1 — 时长添加/重命名

| 版本 | 内容 |
|---|---|
| v1.0 | 合并 `time_add_begin/end/only` 三脚本为统一入口；ffprobe 并发 + Shell.Application 兜底；已标记文件三选一策略；Emby 配图 + nfo 标签改写 |
| v1.1 | ffprobe 并发增加 5 秒超时 kill 兜底，超时切入 Shell.Application 并给出黄色警告 |
| v1.3 | 修复时长正则前后瞻导致 `00m10s` 无法识别为已标记文件（改用单词边界） |
| v1.4 | 已标记文件在元信息读取后高亮显示 |
| v1.6 | 引入 `ui.ps1` 配色体系，替换裸 `ForegroundColor` |
| v2.0~v3.x | 尝试用 `arrow_select` 做菜单，预览后选单重叠未能解决，暂时放弃 |
| v4.1 | nfo 改写前自动生成 `.bak` 备份，撤销时还原 |
| v4.2 | 新增孤立 nfo/图片检测（删前 `.bak` 备份，撤销可还原） |
| v4.4 | 主菜单简化写法，回车默认 `1` |
| v5.0 | **交互方案重构**：弃用 `Get-SingleKey`，全面替换为 `Select-Horizontal`，彻底解决 Arrow-Menu 多级嵌套导致的预览表重影/错行 |
| v5.3 | `Select-Horizontal` 迁入 `ui.ps1` 作为公共组件 |
| v5.4 | 新增外层 `while($true)` 实现「重新开始」 |
| v5.7 | 修复二/三层 `q`/`Esc` 误退出（`$null` 用了 `break` 跳出外层循环） |
| v5.8 | 孤立清理、逐文件确认全部改为横向菜单 |
| v5.9 | nfo 标签改写逻辑重构：视频改名预览后独立扫描 `.nfo`，单独出差异表再决定 |
| v5.10 | 新增「最终执行预览」重绘模块，TAB-SYNC 特殊标记 |
| v5.11 | 修复长文件名截断不足导致下方行错行/挤行 |
| v5.28 | 修复模式三对已有序号文件二次处理时执行段跳号（`00m06s2`→22/32/42） |
| v5.30 | 修复 `RENAME-EXT` 附属文件原名=新名时的幽灵输出 |
| v5.31 | **nfo 写入加锁**：强制基名推导 `.nfo`、写入前校验扩展名、`.bak` 字节级复制、编码探测后按原编码回写 |
| v5.32 | 记录孤立文件白名单缺陷（`poster.jpg`、`movie.nfo` 被误判），v5.34 一并解决 |
| v5.34 | **主线修复版本**：① 新增 `Test-ArtBaseName` 统一白名单（16 种词干，覆盖无连字符 `poster`/`movie`、带连字符 `AAA-poster`、尾号 `2`/`-2`/`_2`/` (2)`）；② nfo 写入路径加锁（仅 TAB-SYNC 入口、`OldPath` 撤销、扩展名校验、GB18030 缺失时跳过）；③ XML 内容安全（`SecurityElement::Escape` + `$` 转义 6 处、`$rootTag` 根节点探测）；④ 文件名正则修复（`00m06s2` 不再被误判为未标记）；⑤ 交互与显示（撤销停留、处理目录回显、`[array]::Reverse` 栈语义撤销、表头按视觉宽度对齐）；⑥ 死代码清理 |
| v5.35 | ffprobe 并发与外部进程解耦：单循环「额度内启动 + 轮询收集」，只统计自己启动的进程；超时改用自记 `StartAt`；`try/catch` 包裹进程操作；`2>nul` 屏蔽错误输出 |

### time_clr.ps1 — 时间片断清理（合并版，v6.0 起更名为 time_clear.ps1）

| 版本 | 内容 |
|---|---|
| 旧版 | 4 个独立脚本：`time_clr_begin`（开头）、`time_clr_end`（与 begin 除注释外完全相同，「结尾」**从未实现**）、`time_clr_auto`（任意位置，功能覆盖 begin）、`time_clr_remove`（删除时间片断） |
| v1.0 | 合并为单一入口，两种模式：1=只保留时间、2=删除时间片断；模式 1 新增「位置」子选项（开头/结尾/任意），**「结尾」为本次真正实现**；接入 `ui.ps1`；Emby 配图与 nfo 跟随（复用 `time_add` 词干白名单）；nfo 写入沿用 `time_add` 全部安全锁；PS5.1/7 双兼容 |

> 合并前 4 个脚本约 1800 行，Emby 交互段整段复制 4 份，各自重复定义 `Get-SingleKey`/`Wait-AnyKey`。

### nfo.ps1 — nfo 内部标题同步（v6.0 起更名为 nfo_title.ps1）

| 版本 | 内容 |
|---|---|
| 旧版（v3.7） | 逐键交互、`cls` 手绘标题、裸 `-ForegroundColor`；无条件按 UTF-8 读写；标题直接拼接 |
| v4.0 | 全面重写：编码探测（BOM→严格UTF-8→GB18030）；XML 转义；标签正则改惰性匹配；孤立判定复用词干白名单；孤立清理默认改「跳过」；接入 `ui.ps1` 与 `Select-Horizontal`；撤销改字节级 `Copy-Item` |

### nfo_output.ps1 — nfo 扫描导出 CSV（v6.0 起更名为 nfo_export.ps1）

| 版本 | 内容 |
|---|---|
| 旧版（v2.8） | 双模式（递归开关 + 同名视频匹配）；CSV 列结构；P 暂停 / S 存半成品 / C 继续 / Q 存并退出 |
| v3.0 | 修 `param()` 位置；编码探测；根节点探测 `movie`/`episodedetails`/`tvshow`；孤儿判定复用白名单；`-LiteralPath`；进度行改 `ESC[K`；保留全部原有功能与 CSV 列结构 |

> 本脚本的 CSV 是 `maxm.ps1` 的数据源，**列名属于跨脚本契约**，修改时必须同步 `maxm`。

### maxm.ps1 — TOP XX 文件筛选（v6.0 起真身为 top_finder.ps1，maxm.ps1 保留为入口）

| 版本 | 内容 |
|---|---|
| v1.0~v1.8 | 四维排序（S 大小 / B 码率 / R 分辨率 / D 时长）；UNIX/超长路径支持；纯 XML 解析不依赖 ffprobe |
| v2.x | 新增双模式入口（`param()` 驱动 + 交互模式）；元数据一次 ffprobe 三件套；漏斗式筛选与统计；二次排序；大小过滤 |
| v22.0 | 新增 CSV 分析子菜单（检测当前目录 `nfo_export_*.csv`，可零磁盘 IO 零 ffprobe 注入数据） |
| v3.2~v3.12 | 见本文件的 **v6.0** 章节（列名契约、截断语义、并发解耦、UI 统一、`-DumpAll`、q 返回开头等） |

### ext_lower.ps1 — 扩展名大写转小写

| 版本 | 内容 |
|---|---|
| v1.0 | 仅当前目录，`-cmatch '[A-Z]'` 判定，单键确认 |
| v2.0 | 递归开关；冲突检测（修正大小写误判）；视觉宽度预览表；接入 `ui.ps1`；新增撤销 |

### cn_num2seq.ps1 — 汉字数字转阿拉伯数字（v6.0 起更名为 cn_to_arabic.ps1）

| 版本 | 内容 |
|---|---|
| v1.0 | 当前目录文件 + 一级子文件夹；汉字数字映射（一~十，支持十一/二十/二十三）；单字补零 |
| v2.0 | 修复 `.Replace()` 全串替换导致的拆字 bug（`第十一集`→`第01十01集`）；字符类扩到百/千并整体跳过不支持组合；冲突检测；接入 `ui.ps1`；撤销改菜单选择；扫描用 `-LiteralPath` |

### rl.ps1 — 快捷方式 lnk 目标路径批量替换（v6.0 起更名为 lnk_replace.ps1）

| 版本 | 内容 |
|---|---|
| v1.0 | 读取 `.lnk` 的 `TargetPath`，含 `?`（乱码）的直接跳过；统计总数/乱码跳过数；可选递归扫描子文件夹；确认环节单键无需回车 |
| v2.0 | 完整改造：① 修复空前缀导致路径被删除/每字符插入的严重问题（前缀非空且 ≥3 字符、新旧不能相同）；② 新增「替换后目标是否存在」检查；③ 新增撤销（可还原目标/起始位置/参数）；④ COM 对象改循环外复用；⑤ 接入 ui.ps1、预览表视觉宽度对齐；⑥ 修正 WorkingDirectory 不含末尾反斜杠导致匹配失败的问题 |

> 状态：**v2.0 已改造完成**（接入 ui.ps1、修复前缀校验、新增撤销与目标存在性检查）。

---

## 版本号约定

- **整体版本**（本文档的 `v6.0` 等）：一次成规模的统一改造
- **模块版本**（`time_add` v5.35 等）：单个脚本自身的迭代
- 两者独立演进：整体版本升级时，各模块版本不一定同步跳动
