# 构建与离线测试

[首页](../README.md) · [验证范围](TESTING.md)

## 环境

- Windows x64，64 位 Python 3.10 或更新版本。使用标准库，无需安装 Python 依赖。
- .NET Framework 4.x 的 C# 编译器 `C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe`。
- Visual Studio 2022 Build Tools 的 MSVC x64 编译工具及 Windows SDK。桌面版构建和运行都不需要 CE。
- 首次运行脚本会从 [Lua 官方源](https://www.lua.org/ftp/) 下载 `lua-5.3.6.tar.gz`，也可预先放在 `build/` 目录。每次构建都校验 SHA-256，期望值为 `fc5fd69bb8736323f026672b1b7235da613d7177e72558893a0bdcd320466d60`。

## 从仓库根目录运行

```powershell
python -B build.py --test
```

在 `build/` 中生成桌面 EXE、配套 CT、离线测试程序和 `scope.tsv`。仅构建时省略 `--test`。请保留同一次构建生成的 EXE、`PalDuoLua53.dll` 和 `LICENSE-Lua.txt`。组装发行包请在测试通过后运行 `python -B package.py`，输出位于 `dist/`。旧式编译器可能在 EXE 中写入不同的标识与时间戳，重编译后的 EXE 哈希可能不同。

## 回归检查

- 离线窗口和角色模型检查正常断开、跳过恢复提示、暂停和继续备份。桌面版从 Environment.TickCount 取得无符号 32 位毫秒值，CT 使用宿主提供的 getTickCount。共用逻辑按相邻读数的低 32 位差值累计时间，测试覆盖回绕前后的同伴等待、按键时限、刷新和每 15 分钟备份。两次采样之间须短于一次完整回绕（约 49.7 天）。
- 备份测试在临时目录模拟 CT 的建目录接口，用真实 ZIP 写入逻辑检查 64 MiB 上下边界、CRC、文件内容及旧备份保留。该测试不启动 CE，也不接触真实存档。
- 从 scope.tsv 读取 48 项离线结果，核对 HOTKEYS.md 和 offline.html 的编号、名称、按键、默认值和范围，包括 20 项双人标记及 HTML 筛选分组。
- 构建在 build/artifacts.json 记录同批 EXE 和 CT 的摘要。打包时保留构建目录中的清单和 core.lua，缺失或不匹配时重新构建。测试用副本核对正常 ZIP、校验清单和五种异常 CT 对原产物的保护。

## 代码导航

| 位置 | 内容 |
| --- | --- |
| `src/core.lua` | 桌面版与 CT 共用的 48 项逻辑、角色核验、备份与开关 |
| `src/App.cs`、`src/keys.cs` | WinForms 窗口、运行库接口、快捷键 |
| `src/desktop.lua` | 桌面版 Lua 控件与系统调用适配 |
| `lua_runtime.py` | 编译上游 Lua 5.3.6 x64，静态链接 C 运行库并保留 Lua 许可 |
| `build.py` | 语法检查、生成 CT、编译 x64 桌面程序 |
| `tests/` | 模拟数据、边界条件、开关断言、离线窗口测试 |

离线测试不需要启动游戏。`tests/scope.py` 从核心源码中抽取被测逻辑，注入两套模拟数据。`tests/win_test.py` 在单独的测试编译中禁用连接，并验证窗体行为和嵌入资源。测试编译可能出现 CS0162 警告，原因是测试程序主动使游戏连接分支不可达。发布程序不包含模拟数据。离线测试结论不可外推为联机实测。
