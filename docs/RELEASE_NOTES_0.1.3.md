# Lemon串口监控 0.1.3 发布说明

[简体中文](RELEASE_NOTES_0.1.3.md) | [English](RELEASE_NOTES_0.1.3.en.md)

0.1.3 修复了从 Windows 设置卸载时，系统在请求管理员权限前提示无法访问 `unins000.exe` 的问题。新安装的 0.1.3 采用修复后的卸载入口。已安装的旧版仍需使用原来的卸载程序。

## 本版变化

- 卸载程序移到 `%ProgramFiles%\LemonSerialMonitor Uninstall`。从“设置 → 应用 → 已安装的应用”选择卸载时，Windows 可以先读取程序，再请求管理员权限。
- 安装记录、清理脚本和卸载助手仍保存在受保护的目录中。普通用户无需修改目录权限。
- 后台服务停止后，Windows 可能仍在使用 `clrjit.dll` 等文件。卸载程序会短暂等待并重试。确认文件仍被占用时，卸载程序会请求重启并安排自动续办。
- 卸载失败时，向导会显示清理脚本返回的原因和详细记录路径，方便区分文件占用和权限问题。

## 从 0.1.0 至 0.1.2 更新

**请先停止监控，把需要保留的数据备份到软件管理目录之外。** 完整卸载会永久删除会话、导出文件、设置、日志、缓存和 AI 状态。本版不支持原地覆盖安装。

如果旧版在 Windows 设置中提示无法访问 `%ProgramData%\LemonSerialMonitor\Installer\unins000.exe`，请右键点击“Windows PowerShell”，选择“以管理员身份运行”。在已提权的窗口中执行以下命令。

```powershell
& "$env:ProgramData\LemonSerialMonitor\Installer\unins000.exe"
```

阅读旧版卸载向导中的数据删除警告，确认备份后再继续。如果旧版报“完整卸载失败”，并且卸载记录提示无法访问 `clrjit.dll`，请关闭错误窗口，等待几秒后用上面的命令再试一次。如果仍然失败，请保留安装目录和日志，不要手动删除驱动或安装记录。

如果提示重启，请先保存工作，重启并等待清理完成后再安装 0.1.3。

## 安装要求与验证范围

安装需要 Windows x64 和管理员权限。驱动与安装程序使用本地测试证书签名，没有微软生产签名或 RFC 3161 公共时间戳。经用户同意，安装程序会导入公钥证书，并在需要时启用 `TESTSIGNING` 和提示重启。

安全启动已开启或状态无法确认时，安装程序仍会停止。安装程序不会修改安全启动或 BitLocker 设置。本版未新增 Windows 11 25H2、26H1 或 Windows Server 的实机驱动验收记录。

## 发布文件

1. `LemonSerialMonitor-Setup-x64.exe`
2. `LemonSerialMonitor-User-Manual-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt`
6. `SHA256SUMS.txt`

`SHA256SUMS.txt` 覆盖另外五个资产。运行安装程序前，请用同一版本的清单核对安装包的 SHA-256。软件采用 [MIT 许可证](../LICENSE)，随附的中文操作手册沿用 0.1.1 版。
