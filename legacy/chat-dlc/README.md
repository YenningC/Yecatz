# Yecatz Chat DLC — Legacy

**历史实验，已停用，不参与 1.0.1 的构建或运行。** 当前聊天已集成在 macOS / Windows 主程序中，通过用户配置的 API 工作。普通用户不需要运行这里的安装、下载或训练脚本，也不需要本地模型。

本目录保留早期独立聊天 App、本地 Qwen3 推理和 LoRA 数据准备的探索记录：

- `ChatApp.swift`、`API.swift`：旧独立聊天应用。
- `worker.py`、`download.py`、`setup.command`：旧本地模型运行与安装流程。
- `prepare_data.py`、`train.command`、`lora.json`、`data/`：旧数据准备及训练实验。
- 此处 `persona.txt`：历史角色设定；**当前主程序使用仓库根目录的 `persona.md`**。

这些脚本的依赖、下载地址和运行假设没有随主程序持续验证。保留它们不表示模型已经训练完成，也不表示当前发行包带有本地模型。不要把旧实验环境或模型权重加入发行包。

当前使用说明见 [项目 README](../../README.md)，构建与目录说明见 [开发文档](../../docs/development.md)。
