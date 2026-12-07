# Yecatz for Windows

Windows 版使用 Qt 实现透明桌宠，与 Mac 版共用角色图层和人设。本文对应 **1.0.2**。

## 下载与打开

在 [Releases](https://github.com/YenningC/Yecatz/releases) 下载 `Yecatz-Windows-x64.zip`，解压整个 `Yecatz` 文件夹，运行 `Yecatz.exe`。不要移走 `_internal`；打包版不需要另装 Python 或 croc。

托盘图标和小猫右键菜单可打开聊天设置、衣橱、互动和传文件。常用操作、API 配置与文件传输步骤见 [项目说明](../README.md)。

旧包可能存在发布标签与程序内版本不一致的问题。请先退出旧程序，把 **1.0.1 或更新版本** 解压到新文件夹并运行，完成一次手动更新。确认新版正常后再清理旧程序，不要删除自己存放在旧目录中的文件。

## Windows 差异

- 设置与衣橱保存在 `%APPDATA%\Yecatz`，长期记忆在其中的 `memory.md`，API 密钥保存在系统凭据管理器。菜单「打开记忆文件…」可以查看或修改。
- 阅读模式支持 UTF-8 文本类文件，暂不支持 PDF、Word 或图片。读取失败、未配置 API 或用户取消都不会执行回收站操作。
- 普通模式拖入文件使用系统回收站，不永久删除。传输模式优先处理拖放，并暂停普通点击与回收站功能。
- 更新使用 Windows 安装助手。准备失败不退出旧程序；新版启动失败会回滚。中断后可按提示运行 `Restore-Yecatz.cmd`。

两端使用相同的记忆边界：只记录用户明确提供的稳定事实，忽略临时问题、文件内容和助手回复，保留旧手写笔记。「随天气搭配」默认开启，城市留空时通过 ipwho.is 估算城市并向 Open-Meteo 查询天气；可以手填城市或关闭，手动服饰优先。详细规则见 [项目说明](../README.md#随天气搭配)。

## 开发与构建

需要 64 位 Windows、Python 3.12 和完整项目。在项目根目录打开 PowerShell：

```powershell
.\windows\build.ps1 -Version 1.0.2_W
```

输出 `dist\Yecatz-Windows-x64.zip`。脚本创建独立环境，安装依赖，打包素材、人设、更新助手及 croc；缺少组件或校验失败会中止。完整环境说明、离线准备及 GitHub Actions 入口见 [开发文档](../docs/development.md)。

只运行源码时，可先创建虚拟环境并安装依赖：

```powershell
py -3.12 -m venv .venv-win
.\.venv-win\Scripts\python.exe -m pip install -r windows\requirements.txt
.\.venv-win\Scripts\python.exe windows\yecatz.py
```

源码运行的跨网传输还需要可用的 croc；可设置 `YECATZ_CROC_PATH` 指向自己的 `croc.exe`。正式包会内嵌组件。

## 验证

测试命令见 [测试文档](../docs/testing.md)，实机要求见 [Windows 验收清单](../docs/windows-compatibility.md)。macOS 上运行的 Python 或 Qt 测试不能代替 Windows 的回收站、凭据、多屏 DPI、更新助手和打包程序验证。Mac ↔ Windows 互传及校园网络可达性也应分别记录结果。
