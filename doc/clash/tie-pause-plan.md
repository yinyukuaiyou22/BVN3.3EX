# 拼招「同时」定格：实现计划与记录

> 日期：2026-11-29 ｜ 状态：已实现（待 adl 体感验收）｜ 关联：doc/clash/plan.md、progress.md、recoil-stuck-plan.md

## 1. 目标

拼招判定为「同时」（四级全平、双方弹开）时，加一段短定格，轻击 300ms、重击 400ms；定格同时给全屏闪光与镜头拉近。定格结束后再进入既有的弹开（后退 + 判定压制）。

## 2. 已确认的取舍（用户 2026-11-29 答复）

| 项 | 决定 |
|---|---|
| 观感 | 定格；重击才闪光；重击击倒才拉镜头（zoom 3）（Q1 选 C，2026-11-29 修正） |
| 顺序 | 先定格，结束后再弹开（Q2 A） |
| 轻重口径 | 只看 `HitType.isHeavy()`：重击类 400ms，其余 300ms（Q3 A） |
| 触发范围 | 只在 `TIE`（四级全平），赢家分支不加定格（Q4 A） |
| 定格期无敌 | 算无敌：沿用 `lockClashGuard` 与 `_beHitGap`（Q5 A） |

## 3. 实现

| 改动 | 位置 | 说明 |
|---|---|---|
| 常量 | `GameConfig.CLASH_TIE_PAUSE_LIGHT=300` / `CLASH_TIE_PAUSE_HEAVY=400` | 毫秒；`freeze()` 内部按 `FPS_GAME` 折算帧 |
| 定格 | `EffectCtrl.I.freeze(ms)` | 引擎现成 hitstop：`_freezeFrame = ms/1000*FPS_GAME` → `GameCtrl.pause()`（无参，只停渲染不弹菜单），`renderFreeze` 倒计时后 `resume` |
| 弹开距离 | `doClashRecoil(..., param4)` + `CLASH_RECOIL_SPEED_HEAVY` | 轻击沿用速度 6（距离不变）；重击用 8.4853（≈6×√2），同阻尼下距离 ×2（2026-11-29 用户定） |
| 闪光 | `EffectCtrl.I.shine(0xFFFFFF, 0.35)` | **仅重击**触发；轻击不闪（2026-11-29 修正） |
| 镜头 | `GameState.cameraFocusClash(a,b)` | **仅重击 + 击倒**触发；focus 双方 + `setZoom(5)`，owner 用 ENGINE（FocusWatch 不接管）。**必须临时关 autoZoom**——它每帧按包围盒重算并夹到 autoZoomMax(2.5)，不关的话 3 倍下一帧就被压回 |
| 收镜 | `GameState.holdClashCamera(15)` + `render()` 计时 | 定格期间世界暂停、镜头不渲染，焦距要恢复后才看得见；保持 15 拍（≈0.5s）后 `cameraResumeFromClash()` 还原 autoZoom 并收镜 |
| 探针清理 | `FighterMcCtrler` / `GameConfig` | 删 `DIAG_CLASH_STUCK` 与 P1`P5（[CLASH-RECOIL]/[STUCK-*]/[GUARD-*]）及四个诊断字段 |

调用点：`GameMainLogicCtrler.applyClash()` 的 `TIE` 分支——先 `doClashRecoil`（设速度/判定压制），再闪光、镜头、注册回调、`freeze`。

## 4. 兼容与边界

- 不改裁决规则、打平伤害口径、`clashEnabled` 开关；赢家/输家分支零改动。
- `freezeEnabled` 由 EffectCtrl 统一控制，关掉时定格自动失效，不影响弹开。
- 定格期内世界暂停，AI 与输入都不会推进；恢复后 `_clashRecoilFrame` 继续倒数，6 拍后强制 `idle()` 收招。

## 5. 验收

1. `./build.bat` 零错误（2026-11-29 已通过，launch.swf 35,680,992 字节）。
2. adl：双方同角色、同一重击类招式对撞 → 看到闪光 + 镜头拉近 + 约 0.4s 定格，然后弹开；轻击类对撞 → 约 0.3s。
3. 定格结束后双方能立刻恢复行动，不再卡防御（上一轮 `beafa74` 的验收项仍然成立）。
4. 日志仍有常开的【拼招】行，但不再有探针行。

## 6. 回滚

`git revert` 本次提交；或把 `CLASH_TIE_PAUSE_*` 置 0（`freeze` 内部 <1 会直接 return，等于关定格）。
