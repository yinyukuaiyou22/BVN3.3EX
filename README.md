# BVN 3.3EX

> 基于 BVN 3.3 的 ActionScript 3 / AIR 横版格斗扩展版，支持 Android 实机与 Windows 调试运行。

![Release](https://img.shields.io/github/v/release/yinyukuaiyou22/BVN3.3EX)
![Platform](https://img.shields.io/badge/platform-Android%20%7C%20Windows-2f81f7)

## 功能亮点

- **双页选人**：左右书页各 4×4 格，支持跨书脊移动、分类筛选、名字或 ID 搜索与子角色展开。
- **角色子框**：一个主格关联多个变体，手机长按展开，也支持手柄特殊键。
- **TAG 与多人对战**：支持队伍切人，战斗界面显示队伍成员与当前角色，屏幕按键随控制方切换。
- **拼招与 AI**：轻重击拼招定格、弹开与镜头反馈；HELL、CRAZY 随机纽带加入触发间隔。
- **多端输入**：支持触控、键盘与手柄，手柄键位可在设置中逐键录制。
- **画质与特效**：镜头设置提供四档画质与独立的特效闪光开关。
- **外置资源**：人物、地图、头像、音乐均可从外置目录读取并覆盖内置资源。

## 下载与安装

前往 [Releases](https://github.com/yinyukuaiyou22/BVN3.3EX/releases) 下载最新的**最低资源版 APK**。

最低资源版只内置主程序、基础音效与 2 个人物、2 个辅助、2 张地图的示范内容，其余内容从外置资源目录读取，适合自行整理和更新资源包。

安装方式、外置资源目录与包名说明见 [安装与发布说明](docs/01-安装与发布说明.md)。

## 使用文档

| 文档 | 内容 |
| --- | --- |
| [安装与发布说明](docs/01-安装与发布说明.md) | 安装、更新、最低资源版与完整版区别 |
| [外置资源目录与配置](docs/02-外置资源目录与配置.md) | 五个配置文件、双页选人写法与旧名单转换 |
| [人物子框写法与触发](docs/03-人物子框写法与触发.md) | 子角色配置与触发方式 |
| [常见问题](docs/04-常见问题.md) | 启动、资源与操作问题排查 |
| [发行说明](docs/README.md) | 各版本更新记录 |

## 从源码编译

准备合并了 AIR SDK 的 Apache Flex SDK（验证组合：Flex 4.16.1 + AIR 51.0.1.1），然后在项目根目录运行：

```powershell
$env:FLEX_HOME = (Resolve-Path ./flex4.16.1-air51.0.1.1).Path
./build.bat
if ($LASTEXITCODE -ne 0) { throw "编译失败" }
```

入口为 `BVNscripts/scripts/launch.as`，编译产物为 `tools/Test/launch.swf`。制作 APK 还需要独立的运行资源与签名环境。
