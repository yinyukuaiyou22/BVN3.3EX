# 拼招弹开后双方卡死：定位与修复计划

> 日期：2026-11-29 ｜ 触发：用户报「冲刺重击击倒类招式双方拼招弹开后，双方 AI 站着不动一直耗着」 ｜ 状态：待批准，先做探针（用户已选 A：测试先行）

## 1. 目标

用一轮真机日志把「弹开后卡在防御姿态」的因果钉死，再按日志分支做最小修复。不改拼招裁决规则、不改 AI 难度概率表、不改结算口径。

## 2. 已确认的现象（用户回答 + 两张截图）

- 卡住时两人都在「防御」姿态，站定不动；血条一侧是 1、一侧是较小值（截图里 70 / 1）。
- 触发方式：双方用 U（冲刺重击）对撞，且当时血量正好落在锁血（名刀）可触发的区间。
- 涉事辅助：`tools/Test/assets_slim/fighter/辅助/大妖精.swf`（带锁血 / 名刀机制）。
- 时间条会自己走；挨打应该能解开；玩家侧能不能动未确认（不好复现）。

## 3. 已核实的代码事实

| 事实 | 位置 |
|---|---|
| 弹开只设 `isDefenseHiting=true`、`_defenseHoldFrame=CLASH_RECOIL_FRAMES(6)`、`_beHitGap=6`、`isAllowBeHit=false`、速度 ±6 / 阻尼 0.1、`lockClashGuard(6)`；**不改 actionState、不调 idle()、不重建动作槽** | `FighterMcCtrler.as:408-424` |
| `render()` 见到 `isDefenseHiting` 只调 `renderDefense(false,true)` 然后 return —— 输入、动作槽、移动全部跳过 | `FighterMcCtrler.as:918` |
| `renderDefense(false,true)` 只在「AI 移动方向与 `direct` 不一致」时调 `setDefenseAction(false,true)`；后者会 `goFrame("防御")`、置 `_isDefense=true`、把 `_defenseFrameDelay` 重置为 1 | `FighterMcCtrler.as:1529-1602` |
| `isDefenseHiting` 的解锁条件是「硬直帧归零 **且** `getVecX()==0`」 | `FighterMcCtrler.as:2417-2427` |
| 防御退出靠 `renderDefenseAnimate()`：要求 `ctrl.defense()` 为假且 `_defenseFrameDelay <= -5` 才播「防御恢复」→ `idle()` | `FighterMcCtrler.as:1549-1578` |
| AI「已在防御」分支的表是 `defult=[10,10,10,10,10,10]`，只对目标状态 40/0/21/22/23 例外；目标状态 20（DEFENCE_ING）落默认列 ⇒ 双方都防御时互相维持 | `FighterAILogic.as:506-522` |

## 4. 三个假设（按可能性排序）

- **H1（主）** `isDefenseHiting` 没解锁：速度没归零或状态没被 `idle()/clearState()` 清掉 ⇒ `render()` 永久早退 ⇒ 两人定格在防御姿势、输入全废。
- **H2** 双方 `actionState=20` 互锁：AI 的「已防御」分支对目标状态 20 恒真，谁都等对方先退出，时间条照常走。
- **H3** 动作槽没重建：弹开没有 `idle()/setAllAct()`，若当前动作的收尾帧没跑到 `idle()`，槽位停在 `clearAction()` 后的 null，`renderFloorAction` 的 if 链全部落空。

三个假设都符合「防御姿态、站着不动、时间会走、挨打能解」，所以必须先靠日志分开。

## 5. Phase 0：探针（行为零变化）

开关：`GameConfig.DIAG_CLASH_STUCK`（默认 false）。**不动 `Debugger.as`** —— 它每次 `build.bat` 都会被改 BUILD_TAG，避免混进无关 diff。

打点：

| 编号 | 位置 | 触发 | 内容 |
|---|---|---|---|
| P1 | `doClashRecoil()` 末尾 | 每次弹开 | 一行 `[CLASH-RECOIL]`：id / actionState / _doingAction / isDefenseHiting / _defenseHoldFrame / _isDefense / isDefensing / vecX / direct / hp / qi / isAllowBeHit |
| P2 | `renderDefensHiting()` | 硬直帧已为 0 但 vecX != 0 | 每 30 拍一行 `[STUCK-HOLD]`：id / vecX / _damping.x / actionState |
| P3 | `renderAnimate()` | `isDefenseHiting` 连续 > 40 拍 | 每 30 拍一行 `[STUCK-DEFHIT]`：id / actionState / _doingAction / vecX / isAllowBeHit / 槽位快照（attack/skill1/zhao1/defense 是否非空） |
| P4 | `GameMainLogicCtrler` 或角色侧 | 双方 actionState 都 = 20 连续 > 60 拍 | 每 60 拍一行 `[STUCK-GUARD]`：两边 id / defense 标志 / 距离 |
| P5 | `doDefense()` / `idle()` | 进 / 出防御态 | 一行 `[GUARD-ENTER]` / `[GUARD-EXIT]`：id / from-state / to-state |

所有日志只在开关打开时写，且带节流（P2/P3/P4 每 30`60 拍一次），不影响手机帧率。

## 6. 复现步骤（探针版）

1. RULE CFG 确认 `CLASH=ON`；AI 难度 HELL 或 CRAZY。
2. 双方同角色（斋藤一）+ 大妖精辅助，把血量打到锁血可触发区间。
3. 双方同时用冲刺重击对撞（用户已验证可触发）。
4. 卡住后等 3`5 秒、顺手试一下挨打能否解开，再退出。
5. 回传 `bvn_debug.log`（只需含 `[CLASH]` / `[CLASH-RECOIL]` / `[STUCK-*]` / `[GUARD-*]` 的片段）。

## 7. 判据 → 修法（Phase 1，按日志选一条）

| 日志特征 | 结论 | 最小修法 | 文件 |
|---|---|---|---|
| `[STUCK-DEFHIT]` 持续且 vecX 非 0 | H1 成立 | `doClashRecoil` 不再借 `isDefenseHiting`（或硬直归零后 10 拍强制清 + 速度清零的看门狗） | `FighterMcCtrler` |
| `[STUCK-GUARD]` 双方 20 恒真 | H2 成立 | `updateDefenseAI` 的「已防御」表对目标状态 20 不再 10/10（或加「双方都防御超过 N 拍则解除」） | `FighterAILogic` |
| actionState 停在 10/11 且槽位全 null | H3 成立 | 弹开末尾补 `idle()` 或 `setAllAct()` | `FighterMcCtrler` |

修法只做命中那条，不顺手重构；三条都成立时按 H1 → H3 → H2 顺序分三次提交。

## 8. 兼容与边界

- 不改 `ClashResolver`、裁决四级字典序、打平伤害口径（loseHp 后钳 ≥1 血）、`clashEnabled` 开关。
- 不改 AI 等级 1`5 的任何行为；H2 的改动只落在 HELL/CRAZY 会用到的表上。
- 探针默认关，正式包行为与现在完全一致。

## 9. 验收

- 探针版：`./build.bat` 零错误；一局常规对局无异常日志刷屏；触发场景能产出 P1`P5 之一。
- 修复版：同一复现步骤不再卡；双方能恢复行动；时间条正常；挨打/不挨打都能自然结束僵持。

## 10. 风险

- 不能稳定复现 ⇒ 探针可能空跑。备选：H1 分支的看门狗可以单独先上（低风险止血），但必须先确认不是 H2/H3。
- 锁血 / 名刀辅助可能在 1 血时改写 `isAllowBeHit` / 钢体，探针字段已包含这两项，避免把辅助当替罪羊。

## 11. TDD 路线

项目 TDD 模式为 off，本轮判定 **skipped**：游戏内行为无自动化测试可跑，验证靠真机日志 + 复现步骤；不为探针造测试脚手架。

## 12. 回滚

探针：关掉 `GameConfig.DIAG_CLASH_STUCK`，或 `git revert` 单个提交。修复：同上，另可从 `.backup/` 取单文件。

## 13. 施工记录（2026-11-29）

- 探针已落：`GameConfig.DIAG_CLASH_STUCK` + `FighterMcCtrler` 的 P1（doClashRecoil）/ P2（renderDefensHiting）/ P3~P5（renderStuckDiag）。
- **测试版把开关临时设为 true**，方便直接装机取证；问题定位并修复后必须改回 false 再发版。
- 打包环境坑：`pack_only.bat` 漏了 `icons`（本次已补）；另外 SDK 同时装了 build-tools 33.0.2 与 36.0.0，ADT 会挑 36 并报 `Unsupported usage of main-dex list`，本次用 build-tools 33 的 junction shim（`E:\tmp\air-sdk33`）打包成功。后续再报同一错，先确认 build-tools 版本。
- 产物：`tools/Test/bvn.apk`（约 51.0MB，2026-11-29 19:30）。
