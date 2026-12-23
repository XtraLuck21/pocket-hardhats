# 口袋工地 · Pocket Hardhats

[English](./README.md)　|　**简体中文**

Codex 在几个项目里同时工作时，谁还在忙，谁在等你回复？点开 Mac 菜单栏里的安全帽，就能看到每个会话的状态。

<img src="./Docs/Previews/zh-Hans/team.gif" alt="一个示例会话与三位子代理的状态动画" width="360">

*动图由 1.7.0 源码版用虚构会话渲染。1.7.1 源码版支持一键随机更换工种和配色。下方的 1.6.5 安装包还没有工种、计时和待查看功能。*

## 认识你的工地

- 一个项目对应一组工人，每个会话保留原来的 Codex 名称和固定造型。展开主会话即可看到子代理。
- **右键点击工人所在行**，可以换工种、选安全帽颜色或恢复默认。选择「随机更换」可一次换掉工种和全部配色。六种工种会自动分配并记住，工作时不会轮换。动作体现工种，右侧文字显示 Codex 状态。
- 黄色感叹号表示等你回复，绿色勾旗表示 Codex 有未读结果。菜单栏优先显示「等你」。回复完所有问题后，如果还有未读结果，菜单栏会切换到「待查看」。
- 右侧是本轮总耗时，包含等待。左侧「已等」从提问时单独计时。点「查看最近」可查看已结束会话最后一轮的耗时。
- 支持英文和简体中文，外观可跟随系统或固定为浅色、深色。设置窗口打开时也可以即时显示或隐藏 Dock 图标。你还可以暂停动画，或使用 macOS 的减少动态效果设置。

[六种工种](Docs/Previews/occupations.gif) · [计时和结束状态](Docs/Previews/zh-Hans/crew.gif) · [深色模式](Docs/Previews/zh-Hans/team-dark.gif) · [设置窗口](Docs/Previews/zh-Hans/settings.png)

## 在 Mac 上体验

[下载口袋工地 1.6.5（Apple 芯片版 DMG）](https://github.com/XtraLuck21/pocket-hardhats/releases/download/v1.6.5/PocketHardhats-1.6.5.dmg) · [安装与首次打开](Docs/INSTALL.zh-CN.md)

**预览版 1.6.5** 面向 macOS 14 及以上版本，已在 Apple 芯片的 Mac 上测试。安装 Xcode 及其命令行工具后，在包含 `Package.swift` 的项目根目录执行以下命令。

```sh
Scripts/build.sh --clean
open "dist/Pocket Hardhats.app"
```

打开应用后，点菜单栏的安全帽查看本机会话。界面默认英文。点齿轮，在 Language 中选择「简体中文」。

预构建版本使用本地临时签名，未经 Apple 公证。首次打开下载的副本时，macOS 可能阻止运行。请先阅读[安装与安全说明](Docs/INSTALL.zh-CN.md)。

## 数据和隐私

口袋工地只读兼容的本机 Codex 元数据，不安装钩子，不通过网络发送会话数据，不保存对话内容。工种和外观偏好保存在本机，用会话标识的哈希值关联。项目和会话名称可能包含私人信息，共享屏幕前请收起弹窗。

**本机接入目前只覆盖部分状态。** 缺少可靠回执时不会标记「待查看」，较早的未读结果可能不在列表中。数据库格式可能变化，短暂的工作阶段、普通文字提问和审批请求可能无法识别。证据不足时显示「未知」。具体请求和最终结果请在 Codex 中确认。本项目由独立开发者制作。

## 开发资料

构建后可在已登录的 macOS 桌面运行 `Scripts/qa.sh`。默认使用合成数据。以下开发资料使用英文。

[项目报告](Docs/PROJECT_REPORT.md) · [状态与动作](Docs/STATUS_MOTION.md) · [本机接入](Docs/INTEGRATION.md) · [质量验证](Docs/QA_V2.md) · [协作实验](Docs/EXPERIMENT_REPORT.md) · [仓库结构](Docs/REPOSITORY.md)
