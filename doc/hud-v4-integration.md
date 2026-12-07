# 战斗 HUD v4 对接文档

> 适用：`FlaUi/FIGHT/战斗ui`（XFL）+ `BVNscripts/scripts/net/play5d/game/bvn/ui/fight/*.as`。
> 布局以 `.backup/hud-mockup/index.html`（方案稿 v4）为唯一基准；舞台固定 **800×600**，素材按 **1:1** 摆放，不做整体缩放。
> 素材清单与文字留白见 `.backup/hud-png/manifest.md`；本文只讲「怎么接、接到哪、别踩什么坑」。

---

## 1. 调色板（8+1 色，禁止渐变/噪点/纹理/投影/发光）

| 语义 | 色值 | 用法 |
|---|---|---|
| 墨 | `#1A1A1A` | 深底主体、内槽、名字卡内文字 |
| 黑 | `#000000` | 槽底、外描边 |
| 纸 | `#E8E0D8` | 主要描边、正常填充、纸卡 |
| 纸暗 | `#D8CFC5` | 次要小字、横格线 |
| 纸边 | `#C4B9AC` | 内缘/纸纹线（新增第 9 色，仅线条） |
| 暗红 | `#8B2500` | **只允许落在纸色上**（章、三角、票根） |
| 危险红 | `#C43C1E` | 延迟条、低血外框、CD 未就绪、REC 点 |
| 灰 | `#6B6B6B` | 次要结构、槽内空段 |
| 白 | `#FFFFFF` | 低血填充、高光文字 |

### HP 条定案（本次修正）

| 部位 | 颜色 | 说明 |
|---|---|---|
| 外框描边 | 纸 `#E8E0D8`，2px | 这是「白边框」，保留，但**只做 2px 线**，不再是整块白板 |
| 框体 | 墨 `#1A1A1A` | 与背景拉开，信息不被白块淹没 |
| 槽内底 | 黑 `#000000` | 填充/延迟的衬底 |
| 正常填充 | 危险红 `#C43C1E` | **不再是纸白**；与框、槽分离 |
| 延迟条 | 灰 `#6B6B6B` | 不吃深红压深灰，黑底对比 3.98:1 |
| 低血 | 填充白 `#FFFFFF` + 外框红 `#C43C1E` | 双通道告警 |
| 血量数字牌 | 墨底 + 纸色描边，**56×22** | Courier **18px**，放在血条**外端**（不压剩余血量） |

> 旧版问题：框体整块纸白、填充也是纸白 → 整条读成一块白板。现按上表拆分。

### 气 / 耐力（用户定案）

| 元素 | 规则 |
|---|---|
| 气（气条） | **最多 3 段**（qi 上限 3，不是 4）；填充 **危险红 `#C43C1E`**，不用淡白 |
| 耐（耐力条） | 填充 **纯白 `#FFFFFF`**（白=有耐力）；底槽 **灰 `#6B6B6B`**，不用黑；**满→空**：填充锚在外侧端，随 energy 减少从内侧回收 |
| 气/耐标签 | 字号 11，底牌 22×13 / 20×11（深底 + 纸字，P2 由所在符号镜像处理） |

---

## 2. 布局坐标（1x，800×600，左上角原点）

P1 直接按表；P2 一律 **水平镜像**：`x_p2 = 800 - x_p1 - w`，单元自身 `scaleX = -1`。

| 元素 | 实例名 | P1 (x,y,w,h) | P2 (x,y,w,h) | 备注 |
|---|---|---|---|---|
| 头像框 | `face1` / `face2` | 6,6,110,76 | 684,6,110,76 | 照片窗 (4,4,102,64) 内裁切 |
| 名字卡 | `nameMc` 内 txt1/txt2 | 120,4,251,20 | 429,4,251,20 | 2v2 同卡双名；1v2 只有 P2 双名 |
| 主血条 | `bar1` / `bar2` | 120,28,251,24 | 429,28,251,24 | 槽窗 (5,8,241,8) |
| 计时器 | `timemc` | 中心 400,40（377,17,46,46） | — | 六边形，数字 24px Courier |
| 第二血条 | `bar3` / `bar4` | 120,56,251,18 | 429,56,251,18 | 仅 2v2（P1、P2）与 1v2（P2） |
| 辅助单元 | `fzqi1` / `fzqi2` | 120,58,251,~44 | 429,58,251,~44 | 2v2/1v2 时 y=80（`FightUI.initlize`） |
| ├ 辅助徽章 | `facemc` | 120,58,30,30 | 650,58,30,30 | 肖像窗 (9,9,12,12) |
| ├ CD 条 | `readymc` 下方 | 120,91,30,6 | 650,91,30,6 | **在徽章正下方**，不占整行 |
| ├ 就绪灯 | 8×8 | 156,91 | 614,91 | CD 满亮红，否则灰环 |
| ├ 气条 3 段 | `barmc.bar1..3` | 156,60,215,12 | 429,60,215,12 | 段宽 48、间距 25（0/73/146）；标签「气」22×13 |
| └ 耐力条 | `fzqibar` | 156,76,215,7 | 429,76,215,7 | 标签「耐」16×8（比「气」小） |
| HITS | `hits1` / `hits2` | 20,150 | 660,150 | 章底 36×18，数字在章右（P2 在左） |
| 胜场戳 | `win_p1` / `win_p2` | 中心 342,14 / 360,14 | 440,14 / 458,14 | r=8，最多 2 个 |

越界自检：所有元素 `x>=0, y>=0, x+w<=800, y+h<=600`；`startKOmc` 的卡片均为屏幕居中，不随相机缩放。

---

## 3. XFL 结构（LIBRARY）

| 符号 | 角色 | 关键实例名 |
|---|---|---|
| `元件 64` | `ui_fight` 根 | `nameMc` `hpbarmc` `fzqi1` `fzqi2` `hits1` `hits2` `startKOmc` |
| `元件 39` | `hpbar_mc` 主条容器 | `bar1..4` `face1/2` `timemc` `scoremc` `win_p1/2` |
| `元件 33` | 单根血条 | `hp`(显示血量的) `hp2`(`-hp`) `bar`(Symbol 109 填充) `redbar`(Symbol 106 延迟) `数字`(元件116) |
| `元件 34/35` | 头像框 | 遮罩 (4,4,102,64)；`face` 0.872727（110→96） |
| `元件 37` | 计时六边形 | 46×46，`wuxian`(∞) |
| `元件 24` | 辅助单元 | `facemc` `barmc` `fzqibar` `readymc` `qiLabel` `naiLabel` |
| `元件 15/65/68` | 计时/连击/分数文本 | 内部 `DOMDynamicText name="txt"` |
| `显示名称` | 名字纸卡 | `txt1..txt4`（1v1/2v2/1v2/TAG） |
| `Symbol 108/106/109` | 填充/延迟/双帧 | 右端锚点，`scaleX` 从内侧端消耗 |
| `元件 33.槽底` | 黑槽底 | 纯色黑 `DOMShape` (5,8)-(246,16)，必须在填充/延迟之下；否则掉血后空槽会透出舞台背景 |
| `z_hpbar_thin` 等 | 第二血条 18px 版 | `z_thin_fill` `z_thin_delay` |
| `z_hpbar_p2` / `z_hpbar_thin_p2` | P2 专用**不镜像**条（避免整符号 a=-1 把数字/填充一起翻） | `z_fill_left` / `z_delay_left`，填充锚左（P2 内侧）向外侧消耗 |

帧标签必须保留：`fadin` / `fadin_fin` / `fadout` / `fadout_fin` / `destory`（`hpbar_mc` 另有 `start`/`ko` 等开场标签）。

---

## 4. AS3 契约

| 类 | 取的实例 | 契约 |
|---|---|---|
| `FightUI` | `ui_fight` 根 | `initlize()` 设 `fzqi1/2.y`（1v1/TAG=58，2v2/1v2=80）；`fadIn` 不再整体缩放气条 |
| `FightBar` | `hpbarmc` | 构造后 `bar1/2`；`initExtraHpBars()` 绑 `bar3/4`；`gotoAndStop("fadin_fin")` 后必须 `rebindMainBars()` |
| `FighterHpBar` | `bar1..4` | `setFighter()` / `render()` / `rebindUI(ui)`；镜像按 `transform.matrix.a < 0` 判定，`applyMirror()` 切 `hp/hp2` 帧并反翻数字牌 |
| `FightTimeUI` | `timemc` | 文本 holder 来自 `time_txtmc`；`attach()` 在每次动画换帧后重新挂回当前 `timemc` |
| `FightNameUI` | `nameMc` | 按模式写 `txt1..txt4`；超宽时缩 `scaleX`，不换行、不省略 |
| `QiBar` | `fzqi1/2` | 四段只缩 `barN.fill`，不动段框；气标签字号 8，P2 镜像后再反镜像并把 `x` 补回原宽 |
| `HitsUI` | `hits1/2` | 数字右对齐 `45 - textWidth`；P2 反向偏移 |
| `FightScoreUI` | `scoremc` | 仅街机模式显示 |

**换帧后必须重绑**：`hpbarmc.gotoAndStop("fadin_fin")` 会重建 `bar1..4`，不调 `rebindMainBars()` 就会出现「P2 数字反了 / 血量数字不动」。

---

## 5. 素材 → 用途 → 引用

| PNG（1x） | 用在哪 |
|---|---|
| `face_frame_110x76_1x.png` | `元件 34` 相框 |
| `namecard(_p2)_251x20_1x.png` | `显示名称` 纸卡 |
| `hp_frame(_p2)_251x24_1x.png` | `元件 33` 外框 |
| `hp_frame_thin(_p2)_251x18_1x.png` | `z_hpbar_thin` |
| `hp_low_frame(_p2)_251x24_1x.png` | 低血外框（帧切换） |
| `hp_fill/delay_241x8_1x.png` | `Symbol 108/106` |
| `hp_fill/delay_thin_241x6_1x.png` | `z_thin_fill` / `z_thin_delay` |
| `hp_num_pill_44x12_1x.png` | `元件 116` 数字牌 |
| `timer_hex_46x46_1x.png` | `元件 37` |
| `assist_badge(_dim)_30x30_1x.png` | `元件 24.facemc` / 冷却压暗 |
| `assist_cd_30x6_1x.png` + `assist_cd_fill_27x3_1x.png` | 徽章下方 CD |
| `lamp_on/off_8x8_1x.png` | 就绪灯 |
| `qi_seg_48x12_1x.png` + `qi_seg_fill_45x9_1x.png` | 气条 4 段 |
| `label_pill_qi_18x10_1x.png` | 「气」底（标准） |
| `label_pill_nai_16x8_1x.png` | 「耐」底（更小） |
| `en_frame_215x7_1x.png` + `en_fill_211x3_1x.png` | 耐力条 |
| `tag_pill_26x16_1x.png` | P1/P2 角标底 |
| `win_stamp_on/off_16x16_1x.png` | 胜场戳 |
| `hits_stamp_36x18_1x.png` | HITS 章底 |
| `stamp_secret_84x28_1x.png` | 机密章 |
| `film_perf_v_12x14_1x.png` | 开场胶片齿孔 |
| `card_round/start/ko/winner_*.png` | 开场 / 结算卡 |
| `rec_viewfinder_800x600_1x.png` | REC 取景框 |

**任何 PNG 内零文字**：所有「气/耐/HP/HITS/ROUND/开始/K.O./WINNER/REC/时间码」都由运行时 `DOMDynamicText` 写入。

---

## 6. 流水线

```text
素材生成   python .backup\hud-png\gen.py            # 2x → .backup/hud-png
          python .backup\hud-png\downscale.py       # 2x → 1x → LIBRARY/素材/*_1x.png
刷新位图   .backup/update_bitmaps.jsfl               # library.updateItem，逐张重读源 PNG
发布 SWF   Animate.exe tools/xfl-ui/publish.jsfl     # → BVNscripts/scripts/_assets/swf/fight.swf
编译       ./build.bat                               # 0 错误
装机       .backup/pack_min_sdk33.bat + adb install
验收       adb screencap → 800×600 整屏 + 逐元素 (x,y,w,h) 表
```

> XFL 位图必须由 Animate 生成 `bin/*.dat`；手写 `<DOMBitmapItem>` 会弹「找不到位图」并卡住发布。改图后走 `library.updateItem`，不要手写 dat。

### 6.1 默认「普通资源包」与 APK 分发

默认（非 `min_assets`）普通资源包固定为：`tools/script/其他版本/assets`。

| 部分 | 去向 | 原因 |
|---|---|---|
| `config/`、`effect.swf`、`font/`、`sounds/`、`movelist.jpg` | 打进 APK（`-C tools\script\其他版本`） | 文件名全 ASCII |
| `fighter/`、`face/`、`map/`、`bgm/` | 推到设备 `.../Android/media/air.BVNEXyinyu/BVN/assets/` | 350 个中文/日文文件名，ADT 打包会 exit 12 |
| `swf/` | **不要**打 | 子 SWF 已由 `ResUtils` 从 `EmbeddedAssets` 内嵌 |

- **模拟器里保留这份外部资源，不要删**；`assets_full`（12GB 测试资源）也不要动，切换只靠改名。
- 打包 Android SDK 必须用 **build-tools 33.0.2**。36.0.0 的 R8 会报 `Unsupported usage of main-dex list`（ADT exit 17），可用只挂 33.0.2 的 SDK shim 作 `-platformsdk`。
- 中文文件名资源用 `tar -czf` 单文件 → `adb push` → 设备 `tar -xzf`，避免 `adb push <目录>` 触发 `std::bad_alloc`。


---

## 7. 已知坑

1. **冷启动帧**：`BITMAP_UI` 开启时 `FightBar` 会把 `hpbarmc` 烘成 Bitmap；动态文本必须在烘焙前把 holder 提到顶层，否则文字被烘进快照后不再更新。
2. **镜像**：P2 整个 `hpbar_mc` 是 `scaleX=-1`，读 `scaleX` 不可靠（父级也镜像时相乘为正），一律用 `transform.matrix.a < 0`。
3. **字体**：`Courier New` 已嵌入（`DOMFontItem id=10 embedRanges="1|2|3|4"`），运行时文本统一走 `UIUtils.LOCK_FONT`。
4. **Animate 2024 JSFL**：`importFileToLibrary` 不存在；`importFile` 在当前帧不可用 → 导入素材只能 `updateItem` 或人工导入。
5. **aapt 非 ASCII**：中文/日文素材名打不进 APK，完整素材走 `/sdcard/Android/media/air.BVNEXyinyu/BVN/assets/`。
6. **800×600**：任何元素不得超出舞台；`元件 64` 内实例矩阵是舞台绝对坐标（1 单位 = 1px），不要给父级再加缩放。
7. **槽窗透明**：`hp_frame` 的槽窗是挖空的，`元件 33` 必须在最底层补一块纯黑槽底；否则延迟条追平后，未填充段会透出蓝天。旧 `SPIRITUAL` 位图标签在 `元件 13/25`，换板后要删实例，别叠在新板上。
8. **镜像不要写 scaleX**：`fzqi2` 在 XFL 里是 `a=-1`，Flash 会把它分解成 `rotation=180° + scaleX=1`；运行时再赋 `scaleX=-1` 等于把镜像抵消成正放，P2 气条从 680 向右铺、整段跑出舞台。定位/镜像一律用 `transform.matrix` 整体写回，判定用 `transform.matrix.a < 0`（同 §7.2）。
9. **P2 血条烘帧**：`fadin_fin` 之前的补间帧仍用旧的镜像 `元件 33`（180°→0° 插值会在 SWF 里生成 rotateSkew，0-based frame 23 实测 `sx=1.0066 / r0=0.088 / ty=-26.35`）。`FightBar` 在 `gotoAndStop("fadin_fin")` 同帧 `BitmapData.draw()` 会烘到上一中间帧，旧条残影叠在新 `z_hpbar_p2` 上。`initBitmapUI` / `setLayoutMode` / `fadIn` 之后必须再延迟 2 帧重烘（`_bakeDelay`）。
10. **HP 标签锚点**：`FighterHpBar.applyMirror` 的 `hpLabel` 补偿不能写死 `x=0/28`，要按符号原始 x 补回（`_hpLabelBaseX`）；`z_hpbar_p2` 的 `hpLabelP2` 在 223 且本就不镜像。
11. **bar3 细血条矩阵**：`z_hpbar_thin` 是 P1 版式（左端黑帽、右锚填充），必须是 `a=1, tx=-280`。旧 `元件 39` frame 24 写成 `a=-1, tx=-280`，整条被翻到屏幕左侧，只剩右端一截露在 x≈120（即“3P 血条位置不对”）。XFL 已改；运行时 `FightBar.normalizeThinBar()` 兜底把 bar3 的 `matrix.a` 强制为正，`render()` 里的 `needsBarResync()` 每帧检测 wrapper 是否还指着旧实例，避免入场/换帧时把数字画在旧斜条上。
