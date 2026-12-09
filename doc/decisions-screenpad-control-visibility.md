# 屏幕按键切换控制后的自动显隐（superSkill / special / wankai）

> 决策记录。只记「结论 + 理由」，过程见会话与 `.backup/` 下的产物。
> 相关源码：`screenpad/ScreenPadGame.as`、`ctrl/game_ctrls/GameCtrl.as`、`fighter/ctrler/FighterMcCtrler.as`。

## D1 显隐依据：当前读 "P1" 通道的角色，不固定 P1

- **结论**：`ScreenPadGame.render()` 不再直接读 `p1FighterGroup.currentFighter`，改为在双方 `currentFighter` 中找 `FighterKeyCtrl.inputType == "P1"` 的一方，用它的 `qi` / `hasWankai()` / `fzqi` 驱动 `superSkill` / `special` / `wankai` 三个自动显隐；都找不到时兜底 P1。
- **理由**：
  - 屏幕按键只写 `InputManager.screen_p1`，而 `screen_p1` 只注册在 `"P1"` 输入通道（`GameInterfaceManager.as:721-731`）。
  - `GameCtrl.switchControlPlayer()` 不搬角色，只对调双方 `FighterKeyCtrl.inputType`（`GameCtrl.as:1150-1180`）；切到 P2 后读 `"P1"` 的正是 P2。因此「读 P1 通道的人」就是屏幕按键实际控制的人。
  - `joyTarget = 1/2` 的强制覆盖也自然生效，不需要在 UI 层复制一份 `joyTarget` 判断。
  - 隐藏的按键同时点不动：`ScreenPadBtnBase.checkArea()` 对 `_visible == false` 直接返回 false，所以显隐错误等于功能错误。
  - 控制器查询需要新访问器：`FighterMcCtrler` 增加只读 `getActionCtrler()`；`FighterMain.getCtrler()` 与 `FighterCtrler.getMcCtrl()` 本来已公开，不动。

## D2 否决方案

- **只按 `ScreenPadGame._controllingP1` 选边**：改动最小，但 `joyTarget` 固定、`restartBattle()`、TAG/队伍换人重建控制器后，`_controllingP1` 与实际路由可能不一致，显隐会再次说谎。
- **让 `GameCtrl` 持久保存控制方**，在 `addFighter()` / `setFighterActionCtrl()` / `resetAllFighterCtrls()` 时重放：可以让「切到 2P」跨重启、跨换人保持，但改的是核心输入路由，影响 AI / 2v2 / TAG，风险大，本次不做。

## 待定（本次不改）

1. `restartBattle()` 会 `resetAllFighterCtrls()` → 按队伍重建控制器（`GameCtrl.as:681`、`:725-766`），实际控制回退到 P1；修复后按键显隐会跟随真实控制一起回退，但「切到 2P 跨重启保持」未实现。
2. TAG 换人 `addFighter()`（`GameCtrl.as:404-447`）同样按队伍重建控制器；TAG 模式切到 2P 后换人，新上场的 P2 角色会读回 `"P2"` 通道。
3. 切换按钮（颜色/文字）仍按 `_controllingP1` 显示，未与实际路由同步；上述回退发生时，按钮可能显示与实际控制方不一致。

以上 1-3 的修理方案见 [`decisions-screenpad-control-persistence.md`](decisions-screenpad-control-persistence.md)。

## 验收

- 练习模式：P1 选不能卍解的角色、P2 选能卍解的角色，P2 气满 → 切到 P2，卍解键出现；切回 P1，卍解键消失。
- P1 气 < 100、P2 气 ≥ 100 → 切到 P2，必杀键出现；切回消失。
- P2 辅助槽满 → 切到 P2，辅助键出现；TAG 模式的换人槽判据不变。
- 不切换的普通对局显隐与改动前一致；观战 / VS CPU 不出现误显示。
