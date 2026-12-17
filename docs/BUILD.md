# 构建与离线测试

[首页](../README.md) · [验证范围](TESTING.md)

## 环境

- Windows x64，64 位 Python 3.10 或更新版本。使用标准库，无需安装 Python 依赖。
- .NET Framework 4.x 的 C# 编译器 `C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe`。
- CE 7.7 x64 的 `C:\Program Files\Cheat Engine\lua53-64.dll`。构建脚本会在加载前校验 SHA-256，期望值为 `c95dcdfa0f60f97b43d970d77fd1bb907af4de04b500a3c89a99600b20b35bd2`。

## 从仓库根目录运行

```powershell
python -B build.py --test
```

在 `build/` 中生成桌面 EXE、配套 CT、离线测试程序和 `scope.tsv`。仅构建时省略 `--test`。仅分发正式 EXE 和 CT，请勿把整个构建目录作为安装包。旧式编译器可能在 EXE 中写入不同的标识与时间戳，重编译后的 EXE 哈希可能不同。

## 代码导航

| 位置 | 内容 |
| --- | --- |
| `src/core.lua` | 桌面版与 CT 共用的 48 项逻辑、角色核验、备份与开关 |
| `src/App.cs`、`src/keys.cs` | WinForms 窗口、运行库接口、快捷键 |
| `src/desktop.lua` | 桌面版 Lua 控件与系统调用适配 |
| `build.py` | 语法检查、生成 CT、编译 x64 桌面程序 |
| `tests/` | 模拟数据、边界条件、开关断言、离线窗口测试 |

离线测试不需要启动游戏。`tests/scope.py` 从核心源码中抽取被测逻辑，注入两套模拟数据。`tests/win_test.py` 在单独的测试编译中禁用连接，并验证窗体行为和嵌入资源。测试编译可能出现 CS0162 警告，原因是测试程序主动使游戏连接分支不可达。发布程序不包含模拟数据。离线测试结论不可外推为联机实测。
