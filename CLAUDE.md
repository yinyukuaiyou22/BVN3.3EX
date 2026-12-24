# BVN 项目开发手册

## 目标与边界

本项目是 ActionScript 3 / AIR 游戏。可编译源码基准为 `BVNscripts/scripts/`；参考目录只用于阅读比对，不作为提交源。生成的 APK、SWF、ANE、测试资源和 `.backup/` 保留本地，APK 仅作为 GitHub Release 附件。

所有回答和提交说明使用中文。修改前先在 `.backup/` 建立带时间戳副本；不删除用户文件；每次源码修改后运行 `./build.bat`。

## 关键源码

| 模块 | 文件 |
|---|---|
| 资源统一加载 | `BVNscripts/scripts/net/play5d/game/bvn/ctrl/AssetLoader.as`、`AssetManager.as` |
| 外部扫描与配置合并 | `BVNscripts/scripts/net/play5d/game/bvn/ctrl/GameLoader.as`、`data/GameData.as` |
| Android 文件封装 | `BVNscripts/scripts/net/play5d/game/bvn/mob/utils/ANEFileReader.as` |
| ANE Java/AS3 | `extensions/BVNFileReader/` |
| Android 打包 | `tools/Test/application.xml`、`tools/script/debug_mob.bat` |
| GPU 滤镜位图代理 | `BVNscripts/scripts/net/play5d/game/bvn/views/filter/`、`utils/BlendModeCompat.as` |
| 迁移设计与用户资料 | `doc/external-fighter-37/` |

## 文档地图（AI 检索入口）

**文档分两处，别搬错：开发向在 `doc/`（下表的树），用户向在根目录 `docs/`（README + 01 安装发布 / 02 外置资源与配置 / 03 人物子框 / 04 常见问题 / 05 发行说明，2026-11-18 定）；根目录只保留 `CLAUDE.md` / `AGENTS.md` / `README.md` 三个入口文件。**
**开发向详细索引（含每个文件用途 + 「按主题快速定位」表）见 [`doc/README.md`](doc/README.md) —— 找开发文档先读它。**

```text
doc/
├── README.md                  ← 文档总索引（先读）
├── agent-rules.md             AGENTS.md 的细则层（分支策略 / 工作流 / 变更台账）
├── AI-SYSTEM-DOC.md           PC 分支 AI 系统说明〔历史文档，基准路径已失效〕
├── architecture.md            工程结构 / 模块清单 / 路径依赖图
├── ane-dev-guide.md           ANE 开发指南
├── runtime-pitfalls.md        运行时踩坑速查 + 开发日志〔改移动端 / fighter 前必读〕
├── gpu-filter-proxy.md        GPU 模式滤镜位图代理层（附录 A 改动履历 / 附录 B 错误经验）〔外部包挂滤镜 / 时停灰度必读〕
├── select-regression-matrix.md 选人界面回归测试矩阵（原在 BVNscripts/scripts/，2026-10-21 移入）
├── menu-layout-decisions.md   主菜单排版决策 D1~D13（改菜单只动 GameInterfaceManager / MenuBtnGroup）
├── decisions-*.md             决策记录：人物包整合 / HELL 随机纽带连招 / AGENTS.md 精简 / 选人视频
├── 未入包角色清单.md          精简包还没装哪些角色（2026-11-01 基准，352 个 / 5612 MB）
├── _api_doc.txt               类与方法签名速查 dump
├── 37-extended/               3.7 扩展版参考源码拆解（6 册 + glossary；先读 00-README）
│                              相机 / JSON 地图 / 自绘 UI / 手柄+重开 / 自动更新 / 差异清单
├── 38-rule-stage/             3.8 独立规则设置界面（rule-stage.md 详解 / plan.md 移植计划）
├── gamepad/gamepad.md         手柄支持：入口路径 / 默认表与设备差异 / 虚拟手柄测试台 / 日志判据 / 待办
├── ane/                       ANE 专题（proposal / high-level / detailed / tasks）
├── crazy-ai/crazy-ai.md       手机端主项目 CRAZY 难度移植记录〔重点〕
├── external-fighter-37/       外置人物迁移（设计 + tasks + template-package）
├── jingji/                    竞技项（设计 + tasks t1…t7）
├── kai-chang/                 开场（proposal + tasks）
├── tag-mode/                  换人模式 TAG（模式 16/17：每方 2 人、辅助键换人、共享血池）
│                              proposal.md / plan.md / progress.md
├── adr/                       架构决策记录（原 docs/adr 并入）
├── plans/                     实施计划（选人界面工具 4 份，含原 `.trae/documents/`）
└── archive/                   归档：过时 / 重复 / 第三方 / 日志（archive/logs/ 为构建日志）
```

不在 `doc/` 下但常用的文档：

| 路径 | 用途 |
|---|---|
| [`doc/runtime-pitfalls.md`](doc/runtime-pitfalls.md) **§9** | **主项目开发日志**：按日期追加的结论记录（新增一批改动后在这里补一行） |
| [`BVNscripts/3.8竞技参考/3.8.8.6新版/CLAUDE.md`](BVNscripts/3.8竞技参考/3.8.8.6新版/CLAUDE.md) | 3.8 竞技版参考代码索引（只读参考；目录内只剩唯一源码树 `src/` + 原版 `launch.swf`） |
| [`doc/archive/_report/`](doc/archive/_report/) | 历史真机诊断报告（ANE / 分支B / GPU 滤镜 / 资源迁移）；原 `tools/Test/_report/` 已于 2026-11-17 清理 |
| `tools/skills-1.2.3/` | 第三方技能包（非本项目文档，原样留存） |

**文档维护约定**：开发向文档进 `doc/`，用户向文档进根目录 `docs/`（两边不互相搬）；新增或移动后同步更新 `doc/README.md` 与上表；过期但仍有参考价值的文档移入 `doc/archive/` 而不是删除；构建日志（`build_output.txt`、`mob_*.log`）属临时产物，留档时放 `doc/archive/logs/`。

## 参考工程索引与专题文档

| 内容 | 文档 |
|---|---|
| **换人模式（TAG，模式 16/17）**：每方 2 人 / 只出场 1 人 / 辅助键换人（无开场动画）/ 换出无敌 2 秒 / 空中换人走鬼步同款时停且扣 60 气 / HP·气·能量·换人槽四人共享；含换人时序、共享池算法、9 个任务与验收清单 | `doc/tag-mode/proposal.md`、`doc/tag-mode/plan.md`、`doc/tag-mode/progress.md` |
| **拼招（对拼裁决）**：四级字典序 重击>击倒>面长>后出、同时出弹开、赢家拿全技能纽带、输家吃打防、2P 一帧补偿方案 | `doc/clash/plan.md`（方案，未实现；含实现难点、逐文件改动清单、实测探针） |
| 3.8 竞技版参考代码索引（AI 进入该目录会自动加载） | [`BVNscripts/3.8竞技参考/3.8.8.6新版/CLAUDE.md`](BVNscripts/3.8竞技参考/3.8.8.6新版/CLAUDE.md)（只读参考，不改造；2026-11-17 四份反编译树已合并为 `src/`） |
| **3.7 扩展版参考能搬什么 / 相机·JSON 地图·自绘 UI·手柄·自动更新怎么实现**：含 227 个独有类逐类清单、39 个主项目独有类「别覆盖清单」、同名陷阱、移植可行性 | `doc/37-extended/00-README.md`（导航）→ `01-diff-inventory.md`（先看「别覆盖清单」）→ 02~06 各册 |
| 3.8「独立规则设置界面」实现详解 + 3.3↔3.8 规则项对照 + 移植要点 | `doc/38-rule-stage/rule-stage.md` |
| PC版工程新增独立规则页的实现计划（含改动清单与坑） | `doc/38-rule-stage/plan.md` |
| **手机端主项目** CRAZY（疯狂）人机难度**移植记录**（源：`BVNscripts/3.7扩展版参考/scripts/` 的最难档；旧稿写的 `Shonen-Clash-main/` 路径已不存在）：档位机制、逐项移植对照、调参坑、回滚 | `doc/crazy-ai/crazy-ai.md` |
| PC 分支全量 AI 系统说明（**基准路径 `BVNscripts/PC/` 已不存在，属历史文档**；读结论前先核对路径） | `doc/AI-SYSTEM-DOC.md` |

规则页相关约定：竞技规则项走 `ConfigVO` 字段 + `optoinKey` 字符串绑定（注意是错拼）；UI 复用设置界面框架，新元件 AS 链接 `rule_ui`（在 setting.fla 内），角色实例名 `yuna`；改过 UI SWF 后必须重跑 build（编译期内嵌）。

AI 难度相关约定：`AI_level` 共 7 档（1 VERY EASY … 6 HELL、7 CRAZY），主项目 `FighterAILogicBase.getAIResult()` 新增的第 7 个参数 `param7` 是 CRAZY 专属列，**概率表不补第 7 列即回落 HELL**，所以等级 1~6 不受影响；`updateContOrder()` 用 `sortOn("order", 2 | 0x10)`（`2`=DESCENDING、`0x10`=NUMERIC）⇒ **order 越大优先级越高**，调优先级别写反；改 AI 后必须跑 `./build.bat`。详见 `doc/crazy-ai/crazy-ai.md`。

随机纽带连招约定（2026-10-13 新增）：HELL/CRAZY 下 `FighterAILogic.updateLinkAI()` 在**非出招态**（`NORNAL`/`JUMP_ING`）从可用纽带里随机挑一个非基础动作执行，order 取 999 压过同帧其它候选，概率门 HELL 6/10、CRAZY 10/10；**只能做在非出招态**，因为 `doAction()` 每次起手都 `clearAction()` 清空全部纽带；**2026-11-28 节流**：接招成功后 `_linkGap`（40 拍；AI 逻辑 30Hz，≈1.33 秒）内不再掷（成功路径必须 `return`，别把冷却清 0 又落回掷骰段 —— 那等于每帧必接），目标无敌/击飞/倒地/死亡不掷，池里还有别的候选时不连续复读同一招；判定面来自角色 MC 的 `AImain`，**AImain 缺失时必须走距离回退**（`FighterMC.initHitRange()` 会因缺 AImain 抛错）。详见 `doc/crazy-ai/crazy-ai.md` §10 与 `doc/decisions-ai-link-chain.md`。

## 书本选人

- 资源使用 `FlaUi/新翻页-双页.fla`，用 `tools/xfl-ui/publish_select_book.jsfl` 独立发布，再核对并更新 `EmbeddedAssets.as` 引用的 `_assets/swf/select.swf`。主舞台只留样件。BookSearch 在当前列表内定位角色。BookTabs 在运行时从 bg 下方的书本 Shape 拆出普通和选中书签并补齐封皮，依赖 800×600 舞台与原书本位置。
- FighterModel 从内置及外置 fighter.xml 读取 categories，见 [配置示例](doc/fighter-categories.example.xml)。将 tools/xfl-ui/category 中的预设图标放到 assets/category/。扩展编号按配置顺序显示，仅展示有可选主格的扩展分类，未定义的归其他，通用随机仅在全部，阵营随机随编号分类。SelectFighterStage 切换时重排主格，子框随主格，保留双方选择。WinUI 仅显示时把大于 1 的编号映射到死神。
- `SelectStageConfigVO` 支持在 `char_list`、`assist_list` 下逐屏写 `page`，每屏分 `left`、`right`。每侧顺写最多 16 个 `item`，或写最多 4 个 `row`，每行最多 4 格。空 `item` 可留位。示例见 [双页配置](doc/select-book.example.xml)。
- `SelectCharListConfigVO.bookLayout()` 在外部角色追加后生成独立视图。手排页之后追加新屏，旧名单按非空项顺序先左后右，旧版偏移不叠加。原始名单继续供可选性查询使用。
- `SelectFighterStage` 计算分页和光标坐标，`SelectUIFactory` 与 `SelectedFighterUI` 使用独立的 bookP1、bookP2，队伍排序仍用原元件。键盘跨书脊保持同行。

## 外部资源契约

应用 ID 取自 `tools/Test/application.xml` 的 `<id>`（当前为 `BVNEXyinyu`），安装包名是 `air.BVNEXyinyu`，外置根目录是 `/storage/emulated/0/Android/media/air.BVNEXyinyu/BVN/assets/`（2.0.5 之前的旧包名是 `air.com.bvn.yy798`，两者是独立应用，可同时安装、存档不互通）。目录约定为 `config/`、`fighter/`、`face/`、`map/`、`bgm/`、`sounds/`。

> **为什么是 `Android/media` 而不是 `Android/data`**（2026-10-09 真机实测，Android 13 / vivo V2073A）：
> `Android/data/<pkg>/` 只能由 Android 框架通过 `getExternalFilesDir()` 创建，应用用原始路径 `mkdir` 必失败（`Error #3001`）；
> `Android/media/<pkg>/` 则可被应用**零权限自行创建并写入**。首启由 `GameLoader.ensureExternalDirs()` 自动建 `fighter/map/face/bgm/config` 五个子目录。
> 中文文件名不要直接 `adb push`（会截断，如 `七夜.swf`→`七夜.`）；正确做法是 `tar` 打包后 push 再 `tar xf` 解包。

`fighter.xml` 定义人物；`assist.xml` 定义辅助；`map.xml` 定义地图和地图 BGM；`select.xml` 决定人物/辅助是否在选人界面出现；`preload.xml` 定义预加载资源。

`AssetLoader` 的解析顺序固定为：绝对路径直读；`assets/...` 相对 URL 规范化后先查外置目录；不存在时加载 APK 内置 URL。日志使用 `EXT-RESOLVE` 标记命中来源。外部人物必须同时拥有 XML `<fighter id>`、可读取的 SWF 和 `select.xml/char_list` 中同名 `<item>`；缺少 SWF 时不进入可选列表。

主项目流程是：APK 配置初始化模型，`GameLoader` 扫描外部 SWF 建立占位 VO，再合并外部 XML 覆盖元数据，最后在选人界面构建前完成 `select.xml`。内置人物 ID 冲突保持内置优先。

## ANE 现状：已按设计停用（勿再重复攻克 #2113）

**结论（2026-10-09）**：`com.bvn.filereader` 在本工具链上**无法加载**——`ExtensionContext.createExtensionContext()` 恒抛
`Error #2113: Provided parameter LoaderContext.SecurityDomain is from a disallowed domain.`，失败点在 AIR 运行时的
`flash.external::ExtensionContext$/_createExtensionContext()`，**早于任何 Java 代码**（logcat 有 `initialize() called`，从无 `createContext() called`）。

已逐项实测排除的 8 类变量（真机探针见 `tools/Test/ane_probe/`，报告见 `doc/archive/_report/2026-10-09_ANE-诊断报告.md`）：
ANE 自身实现 / 命名空间 26.0·32.0 / SWF 版本 37·43 / `supportedProfiles` / Adobe 原版 AIR 33.1.1 / **第三方 ANEToolkit 对照组** / 去掉 `android:debuggable` / **`application/51.0` 现代 Gradle 打包路径**。
第三方 ANE 与 Adobe 自家 SDK 同样失败 ⇒ **不是本项目代码问题，是 AIR 运行时缺陷**（上游 `freshplanet/ANE-Alert#12`、`ANE-DatePicker#6` 同栈且无解）。

**因此两个开关职责已拆分，不要混用**：
- `ANEFileReader.EXTERNAL_ENABLED`（默认 `true`）= 外置资源子系统总开关，被 `AssetLoader.findExternalPath()` 与 `GameData.loadConfig()` 读取；
- `ANEFileReader.ANE_ENABLED`（默认 `false`）= 是否尝试创建原生扩展上下文。

⚠️ 把 `ANE_ENABLED` 当总开关关掉会静默废掉整个外置资源链路（曾经踩过）。`application.xml` 的 `<extensions>` 已注释。
真要重启 ANE 路线，必须先找到能加载扩展的工具链（例如 `-target apk`/共享运行时），并在真机上验到 `createContext() called` 再改开关。

（以下三段命令仍是常规构建/打包链路；ANE 相关命令保留以备将来工具链可用时复用）

```text
./build.bat
extensions/BVNFileReader/build_ane.bat
tools/script/debug_mob.bat
```

签名密码只能从环境变量读取，不得写入文档或脚本：

```powershell
$env:BVN_KEYSTORE_PASS = "<本机证书密码>"
tools/script/debug_mob.bat
```

密码、私钥、设备序列号、用户目录和临时日志不得提交。Android APK 白名单不包含 `assets/swf` UI 目录；不要把生成的 APK、SWF、ANE 或测试二进制加入源码提交。

## 真机测试：Shizuku 安装（推荐日常装机，免数据线）

日常真机测试**安装环节走 Shizuku**（手机上直接装，免数据线、免 PC 端 `adb install`）；只有看日志、推拉外置资源或恢复 `min` 资源目录时才需要 adb（同样可用无线调试，不必插线）。

### 1. 手机端准备（一次性配置）

1. 手机安装 Shizuku，以及一个支持 Shizuku 的安装器（如 MT 管理器、Install with Shizuku 等）。
2. 开发者选项里开启「无线调试」，在 Shizuku 里走「通过无线调试启动」配对并启动服务（Android 11+ 全程在手机上完成；Android 10 及以下需先用电脑 `adb shell sh /sdcard/Android/data/moe.shizuku.privileged.api/start.sh` 启动一次）。
3. 在 Shizuku「已授权应用」里给安装器打勾授权。
4. **手机重启后 Shizuku 服务会停止**，需重新启动一次（无线调试方式重启后配对仍在，直接点启动即可）。

### 2. PC 端只打包（不连手机、不碰 adb）

```powershell
$env:BVN_KEYSTORE_PASS = "<本机证书密码>"
tools/script/debug_mob.bat full pack   # 完整包：tools/Test/bvn.apk
tools/script/debug_mob.bat min  pack   # 精简包：tools/Test/bvn_min.apk（只带 min_assets 内置资源）
```

- 第一个参数是模式（`min` 默认 / `full`），**第二个参数 `pack` 让 `debug_mob.bat` 打完包直接结束**：跳过 `deploy-debug.ps1`，不检查在线设备、不 `adb install`、不在结尾 `pause`。脚本内部会先跑 `./build.bat` 编译 SWF，不用提前手动编译。
- 优先用 `debug_mob.bat <mode> pack` 而不是 `pack_only.bat`：前者会先跑 `debug-sdk.ps1`，把打包用的 D8 指到 Build Tools 33.0.2（规避 Build Tools 36 拒绝 AIR 51 main-dex list）；`pack_only.bat` 只打 `bvn.apk`、默认不装机（传 `mumu` 才装模拟器），但直接用系统 SDK、没走 `debug-sdk.ps1`。
- 生成的 APK 在 `tools/Test/` 下，按规则不进 git 提交；用文件传输发到手机即可（QQ/微信文件助手、局域网共享、数据线拷文件都可以——**拷文件不需要 `adb install`**）。

### 3. 手机上用 Shizuku 安装

用已授权 Shizuku 的安装器打开刚拷进来的 APK 执行安装。覆盖安装会保留应用数据和外置目录，效果等同 `adb install -r`。

本地三个打包脚本（`debug_mob.bat`、`pack_only.bat`、`pack_min.ps1`）都用同一张 `flex4.16.1-air51.0.1.1/bin/mycert.p12` 签名，本机自打自装直接覆盖没问题。**如果手机上原先装的是不同证书签的包**（如别人电脑打的包），覆盖安装会报签名冲突（`INSTALL_FAILED_UPDATE_INCOMPATIBLE`）：**别直接卸载**，卸载会连同 `Android/media/air.BVNEXyinyu/BVN/` 下的外置资源一起删掉——先用文件管理器把外置 `assets` 备份到别的目录，再卸载重装、把资源拷回。

**注意与 ADB 部署链路的资源目录差异**：不带 `pack` 跑 `debug_mob.bat` 时，`deploy-debug.ps1` 除安装外还会切换外置资源目录——`min` 模式把 `/storage/emulated/0/Android/media/air.BVNEXyinyu/BVN/assets` 改名为 `assets_full`（让精简包不被外置资源覆盖），`full` / `restore` 模式把 `assets_full` 还原回 `assets`。**Shizuku 安装不会执行这段逻辑**：
- 平时只走 Shizuku 装 `bvn.apk`（`full`）：外置目录原样不动，外置人物/地图直接生效，最省心。
- 以前用不带 `pack` 的 `debug_mob.bat min` 装过精简包，后来改走 Shizuku 装 `full` 却发现外置人物没了：去 `/storage/emulated/0/Android/media/air.BVNEXyinyu/BVN/` 看是不是还留着 `assets_full`——有就用手机文件管理器把它改回 `assets`（若已有 `assets` 先把现有的改名备份，不要让两个目录同时有内容），或者连一次无线 adb 执行 `tools/script/debug_mob.bat restore`（`restore` 模式不检查 `BVN_KEYSTORE_PASS`，但要求设备 adb 在线）。
- Shizuku 安装不会替你启动游戏和抓 logcat，装完在桌面手动点开图标即可。

### 4. 需要日志 / 调试时接无线 adb（也不用数据线）

手机开「无线调试」后，在 PC 上执行（连接端口看「无线调试」首页，不是配对端口；首次配对用 `adb pair <手机IP>:<配对端口>`）：

```powershell
adb connect <手机IP>:<端口>
```

连上后「真机日志」一节的所有 `adb` 命令照常可用；想走脚本装包+部署也可以显式指定设备号：`tools/script/debug_mob.bat full <手机IP>:<端口>`。
注意 `tools/script/fdbg.bat` 是在 PC 上用 `fdb -unit` 跑本地 `launch.swf` 的桌面调试器，不走手机 adb，也不要把它当手机真机断点工具用。

## 真机日志

日志由 `Debugger.as` 写入 `File.applicationStorageDirectory/bvn_debug.log`，路径为 `/data/user/0/air.BVNEXyinyu/BVNEXyinyu/Local Store/bvn_debug.log`（AIR 目录规则 `/data/user/0/air.<id>/<id>/Local Store/`，其中 `<id>` 是 `application.xml` 的应用 ID；改 `<id>` 后包名与这层目录会一起变）。下面的 `adb` 命令在 `adb connect` 无线设备后同样适用（`android:debuggable="true"` 时 `run-as` 可用）。

```bash
adb exec-out run-as air.BVNEXyinyu cat "/data/user/0/air.BVNEXyinyu/BVNEXyinyu/Local Store/bvn_debug.log"
adb logcat -v threadtime | findstr /i "AdobeAIR BVNFileReader ANEFileReader GameLoader EXT-RESOLVE EXT-READ FATAL"
```

`SelectedUI setFighter id=...` 表示角色已进入选人列表；`EXT-RESOLVE ... external` 表示外置命中；`apk-fallback` 表示回退 APK；
`[ANEFileReader] ANE disabled (by design)` 是**期望**输出（单条，无 `#2113`）；`[GameLoader] External dirs FAILED at: ...` 才表示外置目录建不出来，应先核对 `ANEFileReader.EXTERNAL_BASE` 是否落在 `Android/media/<pkg>/` 下。

## 触控事件与设置界面滚动

界面触摸有两条**不报错**的静默失败路径，改触控相关代码前必读（完整机理见 `doc/runtime-pitfalls.md` §3）：

1. **包装类的注册判据**。`SelectFighterItem` / `MenuBtn` 重写 `addEventListener`，把外部回调转挂到 `ui` 上。判据必须是本类登记表 `_listeners[type] == null`，**不能用 `ui.hasEventListener(type)`**：任何直挂在 `ui` 上的监听（例如触屏长按用的 `touchBegin/touchTap`）都会让它误判为"已注册"而静默 `return`，吞掉外部回调。同时必须提供对称的 `removeEventListener` 重写，否则挂在 `ui` 上的 `selfHandler` 无法注销，表现为每帧重复 `addChild` + 每帧写日志（选人界面卡顿与日志刷屏的根因）。

2. **`SetBtnGroup` 设置列表滚不到 APPLY**。滚动由 `_arrowIndex` 驱动（`moveScroll`），而手机端设置界面没有虚拟方向键（`ScreenPadManager` 对非 `GameState`/`SelectFighterStage` 走 `menuMode`），`_arrowIndex` 只能靠点击已可见的行移动；视口外的行又被 `scrollRect` 裁掉且不可命中 → 16~17 行的列表永远到不了末尾的 **APPLY**，而它是 `SettingState` 唯一的保存 + 退出入口。已加 `enableScrollDrag()`（触屏拖拽 + 滚轮）。`scrollRect.y` **增大 = 显示更靠下的内容**，改方向前先对照 `moveScroll` 的已验证符号。

   计算可滚动距离时注意两个量纲陷阱：`_scrollRect` 是**本地**尺寸，而 `SetBtnGroup` 在 `TOUCH_MODE` 下 `scale=1.1`，本地 600 渲染后是 660 游戏单位、超出部分被屏幕裁掉 → 有效视口必须按 `GameConfig.GAME_SIZE.y / scaleY ≈ 545` 算（按 600 算会让末尾 APPLY 卡在屏幕外）；`launch.FULL_SCREEN_SIZE` 是**设备像素**而非游戏单位，不要在本地单位混算里使用它。

长按展开人物子框**只对配了子框的角色生效**：角色级在 `fighter.xml` 写 `plugins=`（母本 138 个 fighter 里 20 个有），格子级在 `select.xml` 的 `<item>` 下写 `<plugin id>` 子节点（现网未使用）；`select.xml` 的 69 个角色格里 20 格带子框。其余角色长按是设计的静默 `return`，不要当成 bug。`灵梦,妹红` 那类 id 是 FLA 示例，母本配置里没有。

真机排查触控时可临时加 `[DIAG6.15]` 前缀日志（`touchBegin` / `touchTap` 落到 `ui`、Stage 侧回调是否触发），验证通过后删除并重编。选人界面格子的预期语义是：首次点击 = 预览，再点同一格 = 确认。

## 受击 / 灵爆状态机（改 fighter 目录前必读）

> 完整因果链、现场判定三问、火/冰/雷放大因素与真机验收断言见 [`doc/runtime-pitfalls.md`](doc/runtime-pitfalls.md) **§7**。

受击僵直、灵爆钢体、灵爆命中是**三个独立计时器**，唯一递减点都在 `FighterMain.renderAnimate()`：

| 计时器 | 递减点 | 归零/触发 |
|---|---|---|
| `FighterMcCtrler._hurtHoldFrame` | `renderHurtAnimate()` | `<= 0` → `hurtResume()` → `idle()` |
| `FighterMain._explodeSteelFrame`（60 帧 ≈2s） | `FighterMain.renderAnimate()` | `<= 0` → `setSteelBody(false)` |
| `FighterMain._explodeHitFrame`（10 帧） | 同上 | `<= 8`（幂等门 `_explodeIdled`）→ `idle()` |
| `FighterMain._replaceSkillFrame`（30 帧，火影侧替身术） | 同上 | `<= 0` → `isAllowBeHit = true` |

**历史事故（2026-10-21 修复）**：`render()` 与 `renderAnimate()` 原先共用一个 try，`render()` 一抛异常（`renderHurtBreak()` 解引用空的 `_actionCtrler`）同帧 `renderAnimate()` 就被跳过，三个计时器同时停摆 → **永久僵直 + 永久金身**；而 `renderHurt()` 的两道安全网又被 `explodeSteelFrame` 门控（自锁）。现行约束：

1. `GameMainLogicCtrler.renderGameSprite()` 中 `render()` / `renderAnimate()` **必须是两个独立 try**，不得合回一个。
2. `FighterMain.renderAnimate()` 调 `_fighterCtrl.renderAnimate()` 也有独立 try，保证计时器永不被控制器链拖死。
3. `renderHurt()` 的安全网门控是 **`explodeHitFrame`**（灵爆命中窗口），**不是** `explodeSteelFrame`（钢体窗口）——后者会造成自锁。
4. `_action.isHurtFlying` 的收状态不能只依赖角色 SWF 帧脚本：`FighterMC.renderHurtFly()` 的 case 3/4 已做引擎兜底（起身 12 帧后 `hurtResume()`）。
5. 移出渲染列表前必须 `FighterMain.resetExplodeState()`（`GameCtrl.removeGameSprite` 已调）：否则 `GlowFilter` 的 `BitmapFilterView` 会作为独立 sprite 永久残留。
6. **逐帧诊断日志一律走 `Debugger.DIAG_HURT`（默认 false）**。`Debugger.log()` 每次 `writeUTFBytes + flush` 同步写 flash，受击期每帧数条会明显拖慢手机帧率。低频判据日志保留常开：`【僵直归零】`/`【僵直恢复】`/`【安全网2】`/`【钢体看门狗】`/`RENDER_ERR[...]`/`FIGHTER_ANIM_ERR`。

## 代码审查与提交

提交前只选择用户明确纳入的文件，并运行 `git diff --check`、`git diff --stat --cached`。扫描密码、令牌、私钥、本机路径、设备标识和临时日志。文档中的 Android 公共路径可以保留，真实设备序列号和签名凭据必须移除。

正常代码只从 `BVNscripts/scripts/` 选择性提交；本轮文档只提交 `README.md`、`CLAUDE.md`。参考代码、`tools/Test/`、模板 ZIP 和 APK不进入源码提交；APK 和模板 ZIP 在 GitHub Release 中作为附件上传。

## 交付验收

- `./build.bat` 通过并生成 SWF；
- ANE 构建和 APK 打包成功；
- 真机日志确认外部人物 ID、SWF 命中和 APK 回退；
- Release 附件是本轮新 APK 和带用户说明的模板 ZIP；
- Git diff 不包含参考源码、测试二进制、凭据或设备隐私。
