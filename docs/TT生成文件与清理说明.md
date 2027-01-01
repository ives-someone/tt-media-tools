# TT 生成文件与清理说明

> 用途：记录本工具集在运行时写进工作文件夹的文件、它们怎么来的，以及哪些会被主菜单 `[7] 清理工具` 清理。
> 维护：新增或改名任何「TT 生成的产物文件」时，同步更新 `modules\clean_temp.ps1` 顶部的匹配规则与本文件，以及 README 的维护约定。

---

## 一、会被清理工具清理的四类文件

### 1. `.embyignore`

| 项 | 说明 |
|---|---|
| 位置 | 执行「菜单 3 → `[3]` 播撒」的当前文件夹及其所有子文件夹 |
| 怎么来的 | 播撒功能把根目录的 `.embyignore` 复制到所有子文件夹；也可选「生成固定模板 `.embyignore` 并播撒」先生成模板（12 行：cover2~5 / thumb2~5 / poster2~5 的 `.*` 规则）再复制 |
| 内容 | Emby 新版忽略规则，让 cover2.* 这类变体图片不显示在文件夹界面 |
| 注意 | 根目录那份是源文件；`.embyignore` 被清理后要播撒得重新准备内容（或用模板重新生成） |
| 清理类型 | `[1] .embyignore` |

### 2. `*.bak`

任意文件名的 `.bak`，不做前缀匹配。来源：

| 模块 | 生成时机 | 文件名示例 |
|---|---|---|
| `nfo_sync_clean` | 改写 nfo 前备份原文件 | `xxx.nfo.bak` |
| `nfo_sync_clean` | nfo 备份名过长时回退 | 原名减末尾 10 字符 + `.nfo.bak` |
| `nfo_sync_clean` | 孤立 nfo / 图片清理前备份 | `xxx.jpg.bak` |
| `nfo_sync_clean` | 用模板覆盖根目录旧 `.embyignore` 前备份 | `.embyignore.bak` |
| `time_add` / `time_clear` | 改写 nfo、清理孤立文件前备份 | `xxx.nfo.bak` |

- 选「撤销」时会自动从 `.bak` 还原并删除对应备份；**保留结果 / 中途退出**时 `.bak` 会留下。
- 清理类型：`[2] *.bak`。

### 3. CSV（只匹配 TT 文件名前缀）

| 文件名 | 来源 | 说明 |
|---|---|---|
| `nfo_export_<时间>.csv` | `nfo_export` / `top_finder` | NFO 资产盘点完整导出（含同名视频匹配） |
| `nfo_export_onlynfo_<时间>.csv` | `nfo_export` | NFO 导出（关闭同名视频匹配） |
| `nfo_export_cleaned_<时间>.csv` | `top_finder` | CSV 分析子菜单输出的清理版 CSV |
| `top_finder_全量数据集_<时间>.csv` | `top_finder`（`-DumpAll`） | 本次扫描到的全部视频数据集 |

- 匹配前缀：`nfo_export_`、`top_finder_全量数据集_`。
- 清理类型：`[3] CSV`。

### 4. TXT（只匹配 TT 文件名前缀 / 精确名）

| 文件名 | 来源 | 生成时机 / 内容 |
|---|---|---|
| `list.txt`、`list_<时间>[_N].txt` | `folder_list` | 文件夹列表导出；已有 `list.txt` 时改用带时间戳的名字 |
| `nfo_map_<时间>_preview.txt` | `nfo_sync_clean` | NFO 同步选「仅导出日志（不改动）」时的预览清单 |
| `nfo_map_<时间>_result.txt` | `nfo_sync_clean` | NFO 同步执行后的结果日志 |
| `nfo_pending_<时间>.txt` | `nfo_sync_clean` | NFO 同步「需修改列表」超过 5 组文件夹时生成的完整清单（孤立清理递归确认清单也预留了同名文件，目前菜单调用传 `-ShowListTxt:$false`，不会生成） |
| `rename_map_<时间>.txt` | `time_add` | 仅映射、未执行改名时的原名 → 新名对照 |
| `rename_backup_<时间>.txt` | `time_add` | 改名备份记录 |
| `time_clear_map_<时间>.txt` | `time_clear` | 清理时长时仅映射 / 备份的原名 → 新名对照 |
| `未找到同名视频文件的nfo列表.txt` | `nfo_export` | 导出时列出没有同名视频的 nfo |
| `本文件夹内文件筛选&排序统计_<...>_<时间>.txt` | `top_finder` | 筛选排序结果（交互模式 / 非交互模式两种命名） |
| `孤立NFO列表_<时间>.txt` | `top_finder` | CSV 分析子菜单：孤立 NFO 路径清单 |
| `不一致NFO列表_<时间>.txt` | `top_finder` | CSV 分析子菜单：不一致 NFO 路径清单 |

- 匹配前缀：`nfo_pending_`、`nfo_map_`、`rename_map_`、`rename_backup_`、`time_clear_map_`、`本文件夹内文件筛选&排序统计_`、`孤立NFO列表_`、`不一致NFO列表_`、`list_<时间>`（`list_` + 8 位日期 + `_` + 6 位时间，可带 `_N`）。
- 精确文件名：`list.txt`、`未找到同名视频文件的nfo列表.txt`。
- 清理类型：`[4] TXT`。

---

## 二、不会被清理的 TT 产物（是结果，不是垃圾）

| 类型 | 文件名 / 目录 | 来源 |
|---|---|---|
| 合并视频 | `合并_<N>段合并 … <合并时长>.ext` | `video_tool` |
| 转码视频 | `<原名>_转码.ext`、`转码成果\` 子文件夹 | `video_tool` |
| 提取的封面 | `<原名>-poster.jpg` / `.png` | `video_tool` |
| 修改封面前的备份 | `<原名>-原封面视频.<扩展名>` | `video_tool` |
| 工具配置 | `modules\video_tool.config.json` | `video_tool` |
| 用户 / Emby 文件 | 视频、图片、`.nfo` 本身等 | — |

---

## 三、清理工具行为摘要

1. 先选扫描范围：仅当前文件夹 / 递归子文件夹。
2. 选清理类型（`.embyignore` / `*.bak` / CSV / TXT 四选一），**只扫描并清理所选类型**；要清多类就重复运行。
3. 默认逐个文件预览确认（`[d]`删除 / `[s]`保留 / `[q]`结束），也可选不预览直接全部删除（先弹风险提示）。
4. 本地路径移入回收站（可从回收站恢复）；UNC/SMB 或网络驱动器回收站不可用，会提示后直接永久删除。

---

## 四、匹配规则在代码里的位置

`modules\clean_temp.ps1` 顶部：

- `$script:CleanCsvPrefixes` —— CSV 文件名前缀
- `$script:CleanTxtPrefixes` —— TXT 文件名前缀
- `$script:CleanTxtExact` —— TXT 精确文件名
- `$script:CleanListRegex` —— `list_<时间>[_N].txt`

`.embyignore` 与 `*.bak` 不做前缀匹配，新增这两类无需改规则。