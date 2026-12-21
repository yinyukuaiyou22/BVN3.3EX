# BVN 3.3EX

基于 BVN 3.3 的 ActionScript 3 / AIR 扩展项目。仓库提供主程序源码、编译所需的内嵌界面资源和辅助工具。构建主程序不需要人物包。实际对战还需要另备兼容的人物、辅助、地图、音效及配置。

## 相对原版的主要扩展

| 模块 | 使用方式 |
| --- | --- |
| 双页选人 | 每屏左右各 4×4 格。通过页角熊爪翻页，方向键可以跨书脊移动。首尾屏不会上下回绕。 |
| 角色子框 | 一个主格可关联多个变体。手机长按展开，支持手柄特殊键。 |
| TAG 与多人对战 | 支持队伍切人，战斗界面显示队伍成员和当前角色，屏幕按键按控制方切换。 |
| 拼招与 AI | 区分轻重击定格和弹开效果，避免连续帧重复判定。HELL、CRAZY 的随机纽带加入触发间隔。 |
| 输入与资源 | 支持触控、键盘和手柄。外部资源可覆盖内置资源，方便独立更新人物包。 |

## 从干净目录编译

Windows 下安装 Java，并准备合并了 AIR SDK 的 Apache Flex SDK。验证组合为 Flex 4.16.1 和 AIR 51.0.1.1。确认 SDK 内有 lib/mxmlc.jar 和 frameworks/libs/air/airglobal.swc。

在项目根目录运行 PowerShell。把第一行替换成自己的 SDK 目录。若 SDK 已放在根目录的 flex4.16.1-air51.0.1.1 下，可以跳过第一行。

```powershell
$env:FLEX_HOME = (Resolve-Path ./flex4.16.1-air51.0.1.1).Path
./build.bat
if ($LASTEXITCODE -ne 0) { throw "编译失败" }
Get-Item ./tools/Test/launch.swf
```

入口为 BVNscripts/scripts/launch.as。EmbeddedAssets.as 直接引用的界面和图标随源码提供，无需安装 Animate。请保留 _assets/swf 下的八个界面文件，特别是带有 bookP1、bookP2 链接的 select.swf。编译产物是主程序 SWF，制作 APK 还需独立的运行资源和签名环境。

## 双页 select.xml 示例

将示例 ID 换成自己的 fighter.xml 和 assist.xml 中已注册的 ID。每个 page 对应一屏，left 和 right 分别指定左右页。角色和辅助可以分别选择旧格式或新格式。

```xml
<select_config>
  <stage_setting>
    <layout x="0" y="0" width="800" height="600" left="0" right="0" top="0" bottom="0"/>
  </stage_setting>
  <char_list>
    <page>
      <left>
        <item>hero_a</item>
        <item>hero_b<plugin id="hero_b_alt"/></item>
      </left>
      <right>
        <row><item>hero_c</item><item/><item>hero_d</item></row>
        <row><item>hero_e</item></row>
      </right>
    </page>
    <page>
      <left><item>hero_f</item></left>
      <right/>
    </page>
  </char_list>
  <assist_list>
    <page>
      <left><item>assist_a</item></left>
      <right><item>assist_b</item></right>
    </page>
  </assist_list>
</select_config>
```

- 每侧可以顺写最多 16 个 item，或用最多 4 行 row，每行最多 4 格。同一侧只选一种写法。
- 示例中 hero_d 位于右页第一行第三格，空 item 留出第二格。hero_f 位于下一屏左上角。
- 旧版行式名单按非空项顺序先左后右自动排版，旧像素偏移不再叠加。外部加载器补入的角色从手排页之后开始。
- 有些模式另读 salect.xml，文件名按原项目保留。两份配置需要分别核对。

### 转换自己的旧名单

使用 Python 3.9 或更高版本。工具写入新文件并拒绝覆盖已有输出。先核对结果，再放入资源包的 config 目录。

```powershell
py tools/script/book_layout.py select.xml select.book.xml
py tools/script/book_layout.py mini.xml mini.book.xml --mini
```

普通名单每 32 人一屏。迷你包只有两人时，--mini 将两人分放左右页。转换仅调整布局，不负责复制人物或生成资源包。

## 运行与排查

外置资源与内置资源目录结构保持一致。先核对 config 中的 ID、人物文件及头像路径，再看日志中的 EXT-RESOLVE。external 表示命中外置，apk-fallback 表示回退到内置。

- [外置资源目录与配置](docs/02-外置资源目录与配置.md)
- [人物子框写法与触发](docs/03-人物子框写法与触发.md)
- [常见问题](docs/04-常见问题.md)
