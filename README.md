# Palworld Duo Helper · 幻兽帕鲁双人助手

**[下载 v05.1 Windows x64 便携包 · 无需安装 CE](https://github.com/Toby0918/Palworld-Duo-Helper/releases/download/v05.1/Palworld-Duo-Helper-v05.1-win-x64.zip)**　·　[发行说明与校验文件](https://github.com/Toby0918/Palworld-Duo-Helper/releases/tag/v05.1)　·　[48 项快捷键](docs/HOTKEYS.md)

适用于 **Steam 1.1.0.106683（构建 27199634）** 的非官方 Windows 工具。手动连接，默认全关。共 48 项操作，其中 20 项可在房主端尝试同步给一位同伴。

> **v05.1 是测试版。** 已通过离线双角色模拟和桌面界面测试。两台电脑之间的实际效果、稳定性与客人免材料尚待验证。请先用单独的测试存档，获得同伴同意后再启用。请勿用于公共服务器、专服或他人的房间。

## 谁来运行

| 你的角色 | 使用方式 |
| --- | --- |
| 单人玩家 | 自己运行，直接使用个人功能 |
| 私人世界房主 | 由你运行，最多一位朋友加入。双方同意后手动开启同步 |
| 加入朋友的世界 | 请朋友作为房主运行。客人无需安装本助手，也不能从客人端连接 |

## 三分钟上手

1. 房主使用 Windows x64 和上述 Steam 游戏版本。**桌面版已附带所需的 Lua 运行库，房主和客人都无需安装 Cheat Engine。**
2. 下载上方的 **win-x64.zip**，右键选择“全部解压”。务必将 `PalDuoLua53.dll` 与 EXE 放在一起，不要单独拖出 EXE。GitHub 的 `Source code` 和 `Code → Download ZIP` 用于获取源码。
3. 从游戏的“开始游戏”进入自己创建的测试世界，下坐骑。运行 `Palworld-Duo-v05.1.exe`，点 **连接游戏**，核对世界名并立即备份。
4. 联机时等唯一的同伴进入并下坐骑。双方确认同意后勾选右上角，再点 **开启双人同步**。点需要的功能，或在游戏前台用快捷键。
5. 退出前按 **Ctrl + F12** 全关，点 **断开并还原**。已经获得的物品、点数和进度可能保留。

| 控件 | 作用 |
| --- | --- |
| Ctrl + F10 | 切换个人常用组，左侧复选框用于选入常用组 |
| Ctrl + F12 | 全部关闭，清除等待并关闭同步 |
| ●双 / ●候 | 房主端已对两人执行 / 正在等待同伴满足条件 |
| 关闭双人同步 | 保留房主个人功能，已启用的世界规则仍可能影响两人 |

## 可选的 CT 入口

已有 CE 使用习惯的玩家可选用包内保留的 v05 CT。**仅此入口需要 [Cheat Engine 7.7 x64 官方下载页](https://www.cheatengine.org/downloads.php)**。在 CE 中打开 `.CT` 后勾选第一行，勿与桌面版同时运行。[旧版 v05](https://github.com/Toby0918/Palworld-Duo-Helper/releases/tag/v05) 仍可下载，旧版 EXE 仍依赖 CE。

桌面版运行库由 [Lua 5.3.6 官方源码](https://www.lua.org/ftp/) 编译，包内附 `LICENSE-Lua.txt`。保留了 v05 的快捷键、参数和备份目录。

## 文档导航

- [安装、备份、开关与常见问题](docs/USAGE.md)
- [48 项功能、快捷键、默认值与作用范围](docs/HOTKEYS.md)
- [双人测试步骤和现有验证边界](docs/TESTING.md)
- [从源码构建与运行离线测试](docs/BUILD.md)
- [版本记录](CHANGELOG.md)

程序会读写所选游戏进程的内存。游戏更新后请停止使用旧版，等待对应构建的验证。此项目未获游戏开发商或 Cheat Engine 官方背书。
