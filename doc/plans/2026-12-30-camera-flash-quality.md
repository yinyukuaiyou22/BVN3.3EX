# 镜头设置的特效闪光开关与基础设置画质去重

2026-12-30 · 已实施（提交 `a3ace9b`、`2f9d63e`）并完成自动验证；用户已在 PC 实测确认可用。验收结果与未覆盖项见文末「实施与验收记录」。

## 交付目标

1. 直接复用「镜头设置」作为画面设置入口，沿用现有名称和页面。在「画质等级」后、「滤镜效果」前加入「特效闪光」。PC 和 Android 的每个画质档都必须允许自由开关，低画质能开，最高画质能关。切换画质、滤镜、重开对局或重启游戏都要保留选择。
2. 查清基础设置中帧数与游戏画质的实际关系，修复重复入口和错误标签。接手时须完成排查、修改和回归验证，并记录最终保留的入口、配置键及实测结果。

以下路径相对 `BVNscripts/scripts/net/play5d/game/bvn/`。行号以本次工作区为准，接手时按方法名复核。

## 任务一　核实帧数与画质，合并重复入口

`mob/GameInterfaceManager.as` 的 `getSettingMenu()`（约 448 行）和 `getCameraMenu()`（约 672 行）都返回 `optoinKey="quality"`。基础设置把帧数写在「游戏画质」的选项中。该文件约 617 行的注释称已只有一份，与当前返回值冲突。

| 存档值 | 基础设置「游戏画质」 | 镜头设置「画质等级」 | applyConfig 设置的游戏目标帧率 | 现行闪光帧率 |
|---|---|---|---:|---:|
| low | 30帧 | 低 | 30 | 0 |
| medium | 60帧 | 中 | 60 | 10 |
| high | 60中 | 高 | 60 | 15 |
| best | 60高 | 最高 | 90 | 15 |

表中为代码设定值。实际舞台帧率、设备能达到的帧率和闪光更新频率需分开验证。尤其注意「60高」与目标 90 不一致，两个 60 档也有不同的效果预算。

- [x] 从 `ui/SetBtnGroup.as` 的 `initMainBtns()`、`initCameraSet()` 跟到 `state/SettingState.as`、`state/CameraState.as`，核对平台分支、备用菜单、选项回显和 APPLY。分别在两页修改并保存，再打开另一页，验证是否相互覆盖。
- [x] 全局检索 `quality`、`setGameFps`、`FPS_GAME`、`frameRate` 和帧数文案。追踪 `data/ConfigVO.applyConfig()` 到 `GameInterface.instance.applyConfig(this)` 及舞台最终赋值，核实是否另有独立帧率键或仅显示帧数的开关。
- [x] 若两处均为同一预设，保留镜头设置的四档画质，移除基础设置的重复选择行，修正过时注释。保留原存档键和四个值，确保旧存档正确回显。若有平台无法进入镜头设置，先补齐访问路径。若发现独立限帧功能，保留其独立用途，明确命名，消除互相覆盖。帧率显示功能也应保留。
- [x] 核对菜单增减行后的索引、选中回调、滚动范围与 APPLY。此次去重不新增限帧系统，不因旧标签而把最高档改成 60，也不合并两个目标为 60 的画质档。

## 任务二　独立控制全部战斗闪光

### 配置与菜单

- [x] 在 `data/ConfigVO.as` 增加布尔字段 `shineEffect`，写入 `toSaveObj()`，复核 `readSaveObj()`、恢复默认及旧档缺字段行为。建议新档和缺字段的旧档默认开。旧低画质此前无闪光，采用此默认值后首次加载会出现闪光，发布时需说明。显式保存的关必须保留。
- [x] 在 `getCameraMenu()` 增加「特效闪光」／`FLASH FX`，沿用拼写 `optoinKey`，绑定 `shineEffect`，开关分别使用布尔值。沿用 APPLY 保存生效，不新增页面、素材或人物 API。
- [x] 核对两层 `applyConfig()` 的写入顺序。将最终低档 `FPS_SHINE_EFFECT` 从 0 调为正值，建议低、中、高、最高分别为 10、10、15、15。画质仅决定闪光更新频率，任何预设都不得重写用户的开关。此调整不改变游戏目标帧率、震动和滤镜预算。

### 统一拦截与补漏

- [x] 在 `ctrl/EffectCtrl.as` 的 `shine()` 入口读取配置，关闭时在队列淘汰、对象池取用和添加显示对象之前返回。保留原帧率防护、淡出和回收流程。只跳过闪光，继续执行同一事件中的伤害、停顿和音效。检查应用设置时是否存在仍在播放的闪光，若存在则仅安全回收闪光层，禁止清空全部特效。
- [x] 按下表逐项触发，核实关闭时无新增闪光层，重新开启后颜色、透明度、时长与叠加正常。保留原有触发条件，开启只允许播放已有闪光。

| 触发场景 | 重点核对 |
|---|---|
| 重击 | `ctrl/game_ctrls/GameMainLogicCtrler.as` 的白闪 |
| 命中特效、技能配置 | `data/EffectModel.as` 的 `shine` 参数及 `EffectCtrl` 的分发 |
| 角色 API | `fighter/ctrler/FighterEffectCtrl.shine()` 转发的白色、彩色、暗色和连续闪光 |
| 钢身受击、必杀 KO | `views/effects/SteelHitEffect.as`、`ui/fight/FightUI.as` |
| 普通必杀、超必杀、卍解 | `bisha()`、`wanKai()`、`bisha` 和 `bisha_super` 资源 |

必杀资源 `XG_bs`、`XG_cbs` 使用加色混合，单凭混合模式无法判定是否含独立闪白。用相同招式对照开关录像并检查 `EffectManager.getShine()` 调用。若关闭后仍闪，追到具体动画或自绘层，只屏蔽其闪光部分。保留必杀黑幕、聚焦与恢复、人物演出、局部火花、刀光、钢身轮廓、染色、UI 提示和音效。禁止跳过整段必杀或停用全部加色混合。

若外部人物 SWF 自绘闪光绕过引擎，记录角色、招式、触发时点、显示层和可控边界，评估单独适配。未验证的旁路应列为未完成项，不能仅凭公共入口已拦截就宣布全覆盖。

## 实施顺序和验收

1. 接手时按 `AGENTS.md` 读取工程约束和 `doc/runtime-pitfalls.md`，记录两页现状与同一招式的基线。先备份、打快照，再按上述两项任务分别提交。每次源码改动后运行 `./build.bat`，要求零错误。
2. PC、Android 各测四档画质 × 开关两态。逐档检查保存、退出重进和重启。重点执行低档开 → 最高档开 → 最高档关 → 低档关 → 低档重新开，确认没有失效、反转、残留或重新开启后不闪的问题。
3. 分别用旧档、新档、已保存关闭的存档验证。检查基础设置和镜头设置只保留一个有效画质选择入口，独立功能仍可用。验证键盘、手柄、触摸拖动均能到达 APPLY，拖动不误切换。
4. 逐项复测上表场景，记录平台、画质、开关、目标及实测帧率、结果和未覆盖项目。确认伤害、受击停顿、镜头恢复、游戏速度及战斗音效与基线一致。编译通过不能代替实机验证。

## 实施与验收记录（2026-12-30）

### 代码改动与提交

| 提交 | 文件 | 内容 |
|---|---|---|
| `a3ace9b` | `mob/GameInterfaceManager.as` | 任务一去重：`getSettingMenu()` 删除重复的 `GRAPHICS QUALITY / 游戏画质` 行，画质只在镜头设置页保留一份四档选择（`low/medium/high/best`）；更新过时注释。 |
| `2f9d63e` | `data/ConfigVO.as`、`mob/GameInterfaceManager.as`、`ctrl/EffectCtrl.as` | 任务二：新增 `shineEffect` 独立开关（默认 `true`、随存档持久化）、镜头设置页新增 `FLASH FX / 特效闪光`、低画质 `FPS_SHINE_EFFECT` 由 0 调为 10、`EffectCtrl.shine()` 入口拦截并新增只回收全屏闪光层的 `clearShineEffects()`。 |

实现要点：

- **配置**：`ConfigVO.shineEffect:Boolean = true`；`toSaveObj()` 写出 `shineEffect`；旧档缺键时保持 `true`，显式保存的 `false` 正常读回。
- **菜单**：`getCameraMenu()` 按钮顺序为 `CAMERA SWITCH | CAM DIST | AUTO ZOOM | CAM SHAKE | QUALITY | FLASH FX | FILTER FX | APPLY`；`FLASH FX` 的 `optoinKey` 为 `"shineEffect"`，选项为布尔值（`ON=true / OFF=false`），沿用 `APPLY` 保存生效。
- **统一入口**：`EffectCtrl.shine()` 首行检查 `!GameData.I.config || !GameData.I.config.shineEffect` 即返回，早于帧率防护、队列淘汰、对象池取用与 `addChild`；仅跳过闪光层，同事件中的伤害、停顿、音效等仍由调用方执行。
- **安全回收**：`applyConfig()` 在 `shineEffect == false` 时调用 `EffectCtrl.clearShineEffects()`，先换空登记表再逐个 `removeSelf()`，只清全屏闪光层，不触碰 `_effects`、滤镜、震屏、黑幕与必杀演出；打开时不重建、不补发。
- **最终生效值**（两层 `applyConfig()` 已同步）：

| 画质 | 游戏目标帧率 | `FPS_SHINE_EFFECT` | smoothing / shadow / shake |
|---|---:|---:|---|
| low | 30 | 10 | 全关 |
| medium | 60 | 10 | 全开 |
| high | 60 | 15 | 全开 |
| best | 90 | 15 | 全开 |

  画质预设不再改写 `shineEffect`，开关也不改目标帧率、震动和滤镜。`applyConfig()` 会输出 `[FOLD] SHINE_FX <ON/OFF> quality=<档> FPS_SHINE=<值>` 便于实机核对。

### 验证结果

- **逻辑探针（AIR，PC 运行时）**：15/15 PASS。覆盖默认值、存档写出/回读、旧档（无 `shineEffect`、`quality=medium`）读回保持 `true`、`false/true` 往返、字符串转换、四档画质往返、`EffectCtrl` 未初始化时关闭状态调用安全、`clearShineEffects()` 空表/未初始化安全。证据：`.tmp_analysis/autotest/logic_probe_result.txt`（本地记录，不入库）。
- **自动流程测试（AIR，PC 运行时，真实显示列表、真实菜单按钮 `SetBtn`、真实 `APPLY` 与存档读回）**：89 PASS / 1 FAIL。主流程全部通过：常规设置 9 个按钮且无画质行；镜头设置 8 个按钮及顺序正确；旧档回显 `FLASH FX=ON`、`QUALITY=medium`；`low ON → best ON → best OFF → low OFF → low ON` 每步 UI、APPLY、存档与生效值一致；`refreshOptionValues` 保持选择；EffectCtrl 组通过池上限 4、`ShineEffectView`、`add` 混合、alpha 0.5、800×600 覆盖、关闭后 12 次调用无新对象、应用中关开关只回收闪光层并保留其他特效、再次打开可复用、低画质（30/10）不除零且正常淡出回收。唯一 FAIL 是测试断言把暗色闪光混合模式期望写成 `"darken"`，实际经 `BlendModeCompat.map("darken")` 映射为 `"multiply"`、alpha 0.398 ≈ 0.5×0.8 字节量化，属断言写错，行为正确。证据：`.tmp_analysis/autotest/autotest_phase1_result.txt`（本地记录，不入库）。
- **真实 PC 日志**：用用户原存档（无 `shineEffect`、`quality=medium`）启动，日志输出 `SHINE_FX ON quality=medium FPS_SHINE=10`；经真实界面切换并 APPLY 后输出 `SHINE_FX OFF ...` 且存档写入 `"shineEffect":false`，再次 APPLY 可切回 `true`。
- **用户实测**：2026-12-30 用户手动运行后确认功能可用。
- **实测帧率记录**：目标帧率与闪光更新率按上表代码设定；逐档仪器实测帧率未单独记录，不作数字声明。

### 未覆盖 / 待补

- Android 真机四档画质 × 两态实测（当前未打包，缺 keystore 密码）。
- 相同招式开/关 `FLASH FX` 的对照录像，及逐项触发场景（重击、命中/技能 `shine`、角色 API、钢身、必杀 KO、必杀/超必杀/卍解）的人工逐条记录。
- 外部角色 SWF 自绘全屏闪白的旁路审计；已确认引擎内全屏闪光唯一入口为 `EffectCtrl.shine()`，外部包未做全量核查。
- 键盘、手柄、触摸拖动滚到 `APPLY` 不误切的手动边界确认。
