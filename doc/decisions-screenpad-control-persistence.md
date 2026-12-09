# 屏幕按键切换控制权：回退与按钮同步（决策 / 修理方案）

> 决策记录 + 修理方案。本文只定方案，不含实现。显隐本身已修，见
> [`decisions-screenpad-control-visibility.md`](decisions-screenpad-control-visibility.md)。

## 背景

手机屏幕按键只写 `InputManager.screen_p1`（`"P1"` 通道）。`GameCtrl.switchControlPlayer()` 不搬角色，只对调双方 `FighterKeyCtrl.inputType`；切到 2P 后 P2 读 `"P1"`、P1 读 `"P2"`。显隐已按「谁在读 P1 通道」修正，但仍有三处不一致：

1. **重启战斗回退**：`restartBattle()`（`GameCtrl.as:627`）调用 `resetAllFighterCtrls()`（`:681` / `:725`）→ `resetOneFighterCtrl()`（`:742`）→ `setFighterActionCtrl()`（`:1125-1148`），按队伍重建 `"P1"`/`"P2"` 控制器。切到 2P 后执行「重启战斗」，实际控制回退到 P1。
2. **TAG / 队伍换人回退**：`addFighter()`（`GameCtrl.as:404-447`）同样按队伍创建 `FighterKeyCtrl`；TAG `doSwitch()` 通过它换人（`TagModeCtrler.as:322` 附近）。切到 2P 后换人，新上场的 P2 角色读回 `"P2"` 通道，屏幕按键失去控制。
3. **切换按钮不同步**：`ScreenPadGame._switchPlayer()`（`ScreenPadGame.as:773`）只翻自己的 `_controllingP1`；`GameCtrl.switchControlPlayer()`（`:1151`）还会按 `joyTarget` 覆盖（`:1156-1158`），且 `resetControlPlayer()`（`ScreenPadGame.as:735`）只重置 UI、不写回 GameCtrl。按钮（`updateSwitchBtn()` `:743`）可能与实际控制方不一致。

## 方案对比

### A. GameCtrl 持有权威控制方（推荐）

- `GameCtrl` 新增 `_controlledP1:Boolean = true`，提供 `controlledP1` getter 与 `setControlP1(value)`。
- `switchControlPlayer()`：保留 `joyTarget` 计算，把 `effectiveP1` 写入 `_controlledP1`，再按它分配双方 `inputType`。
- 抽出 `getHumanInputType(teamId:int):String`：`_controlledP1` 为真时 team1=`"P1"`、team2=`"P2"`；为假时对调。
- `setFighterActionCtrl()`：仅人类 `FighterKeyCtrl` 分支走该 helper；AI 分支保持原样。
- `addFighter()`：仅人类分支走该 helper；AI 分支保持原样。
- `ScreenPadGame.resetControlPlayer()`：算完 `_controllingP1`（练习模式沿用上一局，其余回 P1）后调用 `GameCtrl.I.setControlP1(_controllingP1)`。
- `ScreenPadGame._switchPlayer()`：调用 `switchControlPlayer()` 后，用 `GameCtrl.I.controlledP1` 回写 `_controllingP1` 并刷新按钮；`joyTarget` 固定时按钮显示被强制的一方。
- `updateSwitchBtn()` / `render()` 不再各自维护方向，统一读 GameCtrl 的权威值。

**效果**：重启战斗、TAG 换人、队伍轮替后切人状态保持；`joyTarget` 固定时按钮与实际控制一致。

**风险**：动到输入路由，影响 2v2 / 3v3 / TAG / 键盘双人 / AI P2；必须按下面的矩阵回归。

### B. 只修 UI 真实性（最小）

- 保留现有路由，在 `render()` 或状态变化时从真实 `inputType` 回读控制方，同步 `_controllingP1` 与按钮。
- 优点：风险最小；显隐已经用这条路。
- 缺点：只让 UI 不说谎，「切到 2P」仍会在重启 / 换人后丢失，用户仍需重新切换。

### C. 重建时强制回 P1

- 在 `restartBattle()` / `addFighter()` 后把 `_controllingP1` 与按钮重置为 P1。
- 实现最简，但玩家会感觉切人被系统重置，不推荐。

## 推荐

**A + B 的按钮同步**：GameCtrl 持有 `_controlledP1` 并在所有人类控制器重建路径重放；ScreenPadGame 只读取并显示权威值。显隐继续沿用现有的 `getControlledFighter()`（读 `inputType`），不需要再改。

## 方案 A 的函数级改动清单（不贴完整实现）

1. `GameCtrl`：字段 `_controlledP1`、`controlledP1` getter、`setControlP1()`、`getHumanInputType(teamId)`。
2. `GameCtrl.switchControlPlayer()`：写入 effective 值；用 helper 分配输入通道。
3. `GameCtrl.setFighterActionCtrl()`：人类分支改用 helper。
4. `GameCtrl.addFighter()`：人类分支改用 helper。
5. `ScreenPadGame.resetControlPlayer()`：开局把当前控制方写回 GameCtrl。
6. `ScreenPadGame._switchPlayer()` / `updateSwitchBtn()`：以 GameCtrl 权威值为准。
7. `FighterMain` / `FighterMcCtrler` 不需要再改（显隐用的 `getActionCtrler()` 已存在）。

## 验收矩阵

| 场景 | 操作 | 期望 |
|---|---|---|
| 练习模式 | 切到 2P → 重启战斗 | 仍控制 2P；按钮/显隐一致 |
| VS 人 | 切到 2P → 下一回合 | 仍控制 2P |
| TAG(VS 人) | 切到 2P → 辅助键换人 | 新上场的 P2 角色仍由屏幕按键控制 |
| TAG(VS 人) | 切到 2P → P1 侧换人 | P1 新角色不抢 P1 通道 |
| 2v2 / 3v3 | 切到 2P → 队友上场/轮替 | 新角色继续读 P1 通道 |
| `joyTarget=0` | 切 P1/P2 | 跟随切换，按钮与实际一致 |
| `joyTarget=1/2` | 点切换 | 控制方不越权；按钮显示被强制方 |
| VS CPU / 观战 | 开局 | 默认控制 P1；AI 不受影响 |
| 键盘双人 | 切到 2P | P1 读 P2 键位、P2 读 P1 键位，无双重控制 |
| 新对局 | 非练习模式进入 | 控制方回 P1；练习模式沿用上一局 |

## 待定

1. 新对局是否一律回 P1（建议：除练习模式沿用外，回 P1）。
2. `joyTarget=1/2` 时切换按钮是否置灰/隐藏（建议：保留但显示被强制方）。
3. `_controlledP1` 是否存档（建议：不存档，按局重置）。
4. TAG 模式下双方各自换人后的控制方语义是否需要单独定义。
