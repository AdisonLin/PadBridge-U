# PadBridge U 0.3.4-u1

> **非官方修改版**：本项目基于 [LittleChen12/Pad_Bridge](https://github.com/LittleChen12/Pad_Bridge) 的开源版本 **0.3.4** 修改，与原作者及上游项目没有官方关联。原项目及本项目均采用 **GPL-3.0-or-later** 许可证。

PadBridge U 是面向 Windows 11 的本地优化版，保留上游的 iPad USB / Wi-Fi 扩展与镜像功能，并把应用名称、版本标识和用户配置与上游版本分开。

## 下载

请前往 [GitHub Releases](https://github.com/AdisonLin/PadBridge-U/releases/latest) 下载：

- `PadBridge-U-optimized-windows-x64.zip`：可直接运行的 Windows x64 便携包
- `PadBridge-U-0.3.4-u1-source.zip`：包含驱动载荷的完整构建源码包
- `SHA256SUMS.txt`：应用、压缩包和源码包的 SHA-256 校验值

Git 仓库只保存便于审查和协作的源码、脚本与文档，不提交 `.venv`、构建缓存、运行中的解压目录和大型二进制压缩包。

## 优化内容

1. 启动时不再显示额外的黑色命令行窗口。
2. 从托盘退出时自动强制断开连接、终止后台 worker 并收回虚拟副屏，避免退出后仍能扩展屏幕。
3. 界面进程异常消失时，由界面启动的 worker 会检测控制器进程并自动退出。
4. 优化版使用独立用户配置目录，并在启动时检查上游版本是否仍在运行。

## 使用方法

1. 完整解压应用压缩包。
2. 保留 `PadBridge U.exe` 同目录的 `_internal` 文件夹。
3. 双击 `PadBridge U.exe`。

- 应用名称：PadBridge U
- 显示版本：0.3.4-u1
- 配置文件：`%LOCALAPPDATA%\PadBridge U`、`%APPDATA%\PadBridge U`
- 优化版不会读取或覆盖上游版本 `%LOCALAPPDATA%\PadBridge`、`%APPDATA%\PadBridge` 中的用户数据

## 共享组件

PadBridge U 的应用文件和用户配置与上游分开，但继续使用系统中的 PadBridge 虚拟显示组件：

- `C:\ProgramData\PadBridge\VirtualDisplayDriver`
- `C:\Program Files\PadBridge\DisplayControl`
- Windows 计划任务中的 DisplayControl 组件

这些是扩展屏幕所需的公共组件。应用压缩包包含安装或修复这些组件的载荷，不应只清理旧版应用时直接删除共享组件。

## 仓库结构

- `source\PadBridge\`：优化后的完整源码、测试和上游文档
- `docs\优化说明.md`：优化实现、边界和兼容性说明
- `docs\构建与测试.md`：环境、构建、测试和产物校验说明
- `docs\来源与归属.md`：上游来源、修改内容、许可证和第三方归属
- `NOTICE.md`：简明的非官方修改与许可证声明
- `build-portable.ps1`：构建 Windows 便携版、源码包和校验文件
- `package-source.ps1`：单独生成完整源码包
- `test-isolated.ps1`：使用隔离配置运行测试
- `run-isolated.ps1`：使用隔离配置启动本机构建，供开发测试使用

## 构建与测试

详细说明见 [构建与测试](docs/构建与测试.md)。基本流程：

```powershell
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install --only-binary=:all: -r source\PadBridge\requirements-windows-dev.txt
.\build-portable.ps1
.\test-isolated.ps1 tests\windows -q --deselect "tests/windows/test_user_config.py::test_old_elevated_directory_repair_preserves_settings"
```

首次构建前还需要按构建文档准备 `source\PadBridge\.cache\components\VirtualDisplayDriver.zip`。该文件包含在 Release 的完整源码包中。

## 许可证与归属

- 上游项目：<https://github.com/LittleChen12/Pad_Bridge>
- 上游版本：0.3.4
- 本项目许可证：[GPL-3.0-or-later](LICENSE)
- 第三方组件和上游作者信息：[docs/来源与归属.md](docs/来源与归属.md)
