# 安装和使用 Pocket Hardhats

[English](INSTALL.md) · [简体中文首页](../README.zh-CN.md)

## 设置窗口

首次启动默认英文，独立于系统语言。点底栏齿轮打开独立的 Settings 窗口，在 Language 一行选择“简体中文”。关闭设置窗口后应用继续运行。切回时选 English。更改立即生效，单独保存在当前用户的应用偏好设置中，重启保留。真实项目名、会话标题和昵称保留原文。英文显示 Pocket Hardhats，简体中文显示口袋工地。文件名固定为 Pocket Hardhats.app，应用内切换语言不会改写文件名。系统提供的 Finder 和安装盘文件夹名称由 macOS 决定。

[英文弹窗](Previews/light.png) · [中文弹窗](Previews/zh-Hans/light.png) · [状态与动作（英文）](STATUS_MOTION.md)

**Appearance / 外观** 提供 System（跟随系统，默认）、Light（浅色）和 Dark（深色）。选择对弹窗和设置窗口立即生效，下次启动继续使用。此设置不更改 macOS 全局外观。屏幕顶部的安全帽仍由系统决定深浅。

## 在 Finder 中找到应用

设置底部的 **Show in Finder / 在 Finder 中显示** 会选中正在运行的应用。个人安装路径为 `~/Applications/Pocket Hardhats.app`。Finder 左栏的“应用程序”通常指向共享的 `/Applications`，与个人目录不同。在 Finder 按 ⇧⌘G，粘贴 `~/Applications` 并按回车即可直达。

应用由你手动打开。从 1.6.5 到 1.7.2 均不注册登录项，设置中也没有自动启动开关。若此前在 macOS 中另行添加过登录项，系统仍可能独立启动它。应用不会修改系统列表。

## 安装和重新打开

1. 随附应用面向 Apple 芯片，最低系统版本设置为 macOS 14，在 macOS 26.6 上实测。打开[口袋工地 1.7.2 安装盘](https://github.com/XtraLuck21/pocket-hardhats/releases/download/v1.7.2/PocketHardhats-1.7.2.dmg)，把左侧 **Pocket Hardhats** 拖到右侧“应用程序”（`/Applications`）。仅为自己安装时，在 Finder 按 ⇧⌘G 前往 `~/Applications`，将应用拖到这个目录即可。二选一，拷贝完成后推出安装盘。已有个人安装版时无需重复安装。
2. 从安装位置双击 **Pocket Hardhats**，或按 ⌘空格搜索 **Pocket Hardhats** 并回车。启动会自动弹出 Pocket Hardhats，运行时重新打开也会展开。屏幕右上角会出现像素安全帽。默认只显示菜单栏图标。点外部收起后继续监测，点击安全帽再次展开。菜单栏过满时可先退出全屏或腾出菜单栏空间。
3. 菜单栏一次只显示一种计数，按「等你回复 → 待查看 → 运行中」排序。点开安全帽可以同时看到三种状态，参见[月球邮局动图](Previews/zh-Hans/team.gif)。点击项目名称可折叠项目，点击主会话可收起子代理。通过「查看最近」可查看已结束、出错或状态未知的会话。
4. 窗口中只展示本机记录。若会话名或项目名涉及隐私，共享屏幕前请收起弹窗。对外展示时可以使用仅含虚构会话的[动图](Previews/zh-Hans/team.gif)。
5. 暂停键只停动画，会话继续刷新。系统启用“减少动态效果”时自动使用静态帧。右下角电源键退出应用。下次普通启动会重置折叠状态。

### 读懂顶部提醒

| 优先级 | 状态 | 菜单栏显示 |
| --- | --- | --- |
| 1 | 等你回复 · Needs Input | 感叹号和待回复数量。请回到 Codex 回答问题。 |
| 2 | 待查看 · Ready | 勾号和未读数量。请在 Codex 查看结果。 |
| 3 | 运行中 · Running | 正在工作的工人数，包含子代理。为零时隐藏数字。 |

有一条提问和一条未读结果时，顶部先显示「1 等你」。回复后，如果结果仍未读，就显示「1 待查看」。打开口袋工地的弹窗不会把结果标记为已读。

同一优先级内，分别按提问时间、未读结果完成时间或主会话本轮开始时间从新到旧排序。持续输出或启动子代理不会让运行中的项目来回换位。

### 在 1.7.2 中自定义工人

在工人所在行点右键，通过“更换工种”指定工种，也可恢复自动分配。“更换外观”可以选择八种安全帽颜色。“随机更换”（Shuffle）同时更换工种、安全帽颜色、肤色和工装颜色，会话、状态与计时保持不变。选择“更换工种 → 自动分配”可以只恢复初始工种，保留新配色。“恢复默认工人”将同时重置工种和造型。偏好保留在本机。

右边显示本轮总用时，包含等待回复的时间。名字下方的“已等”从本次提问开始计算。绿色勾旗表示有回执确认的未读结果，请在 Codex 中查看。较早的未读结果可能不会出现。

### 首次打开下载的版本

这个预览版使用本地临时签名，尚无 Apple Developer ID 签名和公证。即使已把应用拷贝到“应用程序”，macOS 仍可能在首次打开时阻止运行，也可能更早阻止打开安装盘。这个检查与读取 Codex 的权限无关。

若提示无法验证开发者或 Apple 无法检查恶意软件，且你确信来源可信、文件未经篡改，可在尝试打开后前往“系统设置 → 隐私与安全性”，为这一项选择“仍要打开”，再按提示确认。受管理的 Mac 可能不允许此操作。如果提示文件损坏、包含恶意软件或会损坏电脑，请停止打开。无需关闭系统安全保护。也可以审阅源码后在本机构建。参见 [Apple 关于安全打开 App 的说明](https://support.apple.com/zh-cn/102445)。

卸载时退出并移走应用即可。

## Dock 显示

[英文设置](Previews/settings.png) · [中文设置](Previews/zh-Hans/settings-dark.png)

- **Show in Dock / 在 Dock 中显示** 默认关闭。开启后出现 Dock 图标，顶部安全帽仍然可用。关闭后 Dock 图标立即隐藏，设置窗口保持打开，顶部菜单栏图标仍可使用。应用使用 [AppKit 激活策略](https://developer.apple.com/documentation/appkit/nsapplication/activationpolicy-swift.enum)。

1.6.5 至 1.7.2 使用同一个应用标识。手动更新前请先退出旧版。重新打开后，可在设置右上角核对版本号，并通过「在 Finder 中显示」检查实际启动位置。

## 识别范围

本机接入为 **PARTIAL**。保留最近 30 条未归档线程并补查活跃会话及其同项目成员。文件发生变化时，Pocket Hardhats 将短时间内的通知合并，约 350 毫秒后重新查询。另有定时刷新兜底，弹窗打开约每 3 秒，关闭约每 10 秒。展开时工人以每秒 6 帧循环，收起时菜单栏至多每秒更新 2 次。没有数据时可以手动重试。

- “运行中”表示轮次尚未结束且有近期证据。只有在检测到尚未完成的对应事件时才显示“思考中”或“输出中”。“已结束”表示最后一轮已完成或被中断。“出错了”表示最后一轮失败。
- 只识别进行中轮次里带有结构化问题的异步消息。当同轮出现新的用户消息、轮次结束或切换时，提醒会清除。无关的用户追问也可能提前清除提醒。普通文本提问、操作审批及测试命令无法可靠识别，请以 Codex 为准。“未知”不会触发等候提醒。
- 桌面版本、存储结构和可访问性会影响结果。无兼容历史库时可能只能看到名字，缺少会话索引时无法列出工人。具体字段、时间边界和隐私说明见[接入说明](INTEGRATION.md)。

## 构建、限定目录和验证

安装 Xcode，选择其命令行工具。在项目根目录（例如 `PocketHardhats/`，包含 `Package.swift` 的文件夹）执行。实测工具链为 Apple Swift 6.3.3。构建生成当前机器架构的程序，未验证 Intel 构建。

```sh
Scripts/build.sh --clean
Scripts/qa.sh
```

需要重新生成安装盘时，构建完成后运行 `Scripts/dmg.sh`。首次打包会用 Python 3 和 pip 将 dmgbuild、ds_store 和 mac_alias 下载到项目的 `.build-package/dmgtools`，仅打包时使用。

退出已有实例后，可限定到当前目录启动。这个筛选使用 Codex 保存的完整工作目录，子目录不会自动合并。

```sh
open "dist/Pocket Hardhats.app" --args --project "$PWD"
```

终端里可指定绝对路径的 `CODEX_HOME` 运行下列二进制。第一条只打印当前项目的汇总，不输出会话名。第二条仅用模拟数据重新生成预览。

```sh
"dist/Pocket Hardhats.app/Contents/MacOS/PocketHardhats" --probe --project "$PWD"
"dist/Pocket Hardhats.app/Contents/MacOS/PocketHardhats" --preview Docs/Previews
```


可在项目目录用同一监听器观察 30 秒状态变化。它只输出数量和时间戳，不会创建会话或触发模型调用。已有活跃工作时，观察其他代理完成即可。没有工作时等待到时退出属于正常行为。

```sh
"dist/Pocket Hardhats.app/Contents/MacOS/PocketHardhats" --watch --project "$PWD" --seconds 30
```

### 1.1.1 跨项目检查

普通启动会查看本机各项目的活动。只有显式指定 `--project` 才会限定目录。用 `"dist/Pocket Hardhats.app/Contents/MacOS/PocketHardhats" --probe-all` 查看实际检测到的活跃项目、会话和工人数量。结束的会话可在“Recent / 查看最近”中查找。
