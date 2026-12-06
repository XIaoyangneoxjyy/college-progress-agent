# 安全规则参考（safe-junk-cleaner）

本文件是安全过滤规则的权威说明，供执行清理任务时核对、审查或向用户解释"为什么保留/为什么清理"。
规则以实现为准：脚本 `scripts/safe_clean.ps1` 中的常量列表是本参考的实现载体。**只可收紧，不可放宽。**

## 1. 不可删除清单（任何情况下）

### 1.1 受保护扩展名（用户资料 + 程序 + 配置 + 代码 + 工程）
| 类别 | 扩展名 |
|---|---|
| 办公文档 | .doc .docx .xls .xlsx .ppt .pptx .csv .odt .ods .odp .rtf |
| 图片 / 设计稿 | .jpg .jpeg .png .gif .bmp .tif .tiff .webp .svg .heic .heif .raw .psd .ai .eps .indd .sketch .fig |
| 视频 / 音频 | .mp4 .mov .avi .mkv .wmv .flv .m4v .mpg .mpeg .3gp .webm .ts .mp3 .wav .flac .aac .ogg .m4a .wma .ape .mid |
| 压缩包 / 镜像 | .zip .rar .7z .tar .gz .bz2 .xz .iso .dmg .001（用户重要压缩包一律保留） |
| 程序 / 安装包 / 组件 | .exe .msi .msp .dll .sys .com .bat .cmd .ps1 .vbs .scr .apk .appx .msix |
| 配置文件 | .ini .cfg .conf .config .reg .properties .plist .toml .yaml .yml .json .xml |
| 代码 / 项目文件 | .html .htm .css .js .jsx .ts .tsx .vue .py .java .c .cpp .h .hpp .cs .go .rs .php .rb .sh .sql .ipynb .md .gitignore |
| 工程 / 数据库 / 邮件 | .prproj .aep .nk .kra .ora .blend .dwg .dxf .skp .blend1 .db .sqlite .sqlite3 .accdb .mdb .pst .ost .eml .msg |
| 证书 / 密钥 / 字体 | .crt .cer .pem .key .pfx .p12 .ttf .otf .woff .woff2 |
| 数据 / 备份 | .dat .bak .old .mdf .ldf .vmdk .vhdx（宁可保留，不可误删） |

### 1.2 受保护文件名（精确匹配）
desktop.ini、thumbs.db、.ds_store、.gitignore、hiberfil.sys、pagefile.sys、swapfile.sys、
ntuser.dat（及 .log1/.log2）、usrclass.dat（及 .log1/.log2）、autorun.inf。

### 1.3 受保护路径片段（路径包含即不扫描、不删除）
- 系统核心：\windows\installer、\windows\winsxs、\windows\system32、\windows\syswow64、
  \windows\systemapps、\windows\servicing、\windows\fonts、\windows\logs、
  \windows\livekernelreports、\windows\minidump
- 系统/用户区：\$recycle.bin、\system volume information、\program files、
  \program files (x86)、\programdata、\appdata\roaming、onedrive、\users\public
- 用户资料目录：\desktop\、\documents\、\pictures\、\music\、\videos\
- 工程与密钥：\.git\、node_modules、.ssh\、.gnupg\

## 2. 扫描范围（白名单，绝不遍历用户资料目录）

| 分类 | 目录 |
|---|---|
| WindowsTemp | C:\Windows\Temp |
| UserTemp | %LOCALAPPDATA%\Temp |
| Prefetch（默认关闭） | C:\Windows\Prefetch（需 -IncludePrefetch） |
| BrowserCache | Chrome / Edge / Brave / Opera / Chromium 的 User Data\*\Cache、Code Cache、GPUCache、Service Worker\CacheStorage、ScriptCache、GrShaderCache、ShaderCache；Firefox 各 Profile 的 cache2、startupCache；IE/Edge Legacy 的 INetCache、WebCache |
| CrashDumps | %LOCALAPPDATA%\CrashDumps |
| DownloadJunk | D:\Downloads / D:\下载 等**明确命名的下载目录**（D 盘其它文件夹一律不遍历） |

## 3. 清理判定规则

候选文件必须同时满足：
1. 位于上表扫描根目录之内；
2. 不命中 1.1 / 1.2 / 1.3 的任何保护；
3. 不带有 System 文件属性（System 属性文件一律跳过）；
4. 不命中用户通过 `-ExcludePath` / `-ExcludeNamePattern` 追加的保护；
5. 满足年龄要求：DownloadJunk 默认 ≥ 180 天（长期未使用）；临时/缓存目录默认不限年龄；
6. DownloadJunk 额外要求：扩展名属于 {.tmp .part .crdownload .download .opdownload .aria2 .yt-dlp .partial .temp .log .dmp .etl}，
   或所在子目录名匹配 cache|缓存|temp|tmp。

## 4. 删除与备份行为

- 默认进回收站（`SendToRecycleBin`），可恢复；超大文件可能因回收站容量限制而跳过。
- `-NoRecycleBin` 为永久删除，**仅当用户明确要求永久删除时**使用。
- `-BackupPath` 提供后，删除前先把文件复制到备份目录（保留相对结构），再执行删除。
- 被占用/锁定/无权限的文件自动跳过（Skipped-Locked），不报错中断。

## 5. 边界情况

- 无 D 盘或 D 盘无下载目录：自动跳过，报告不显示该分类。
- 候选数超上限（默认 200000）：停止枚举并给出警告，绝不静默截断后删除。
- 扫描/删除过程中出现权限错误：静默跳过，不影响其余文件。
- 浏览器正在运行时部分缓存文件被锁定：跳过即可，无需提示用户关闭浏览器（清理后浏览器会重建缓存）。
