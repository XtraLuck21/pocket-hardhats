# 口袋工地 · Pocket Hardhats

[English](./README.md)　|　**简体中文**　|　[下载与版本说明 · v1.9.0](https://github.com/XtraLuck21/pocket-hardhats/releases/tag/v1.9.0)

谁在等你回复，谁已经交工，谁还在忙？点一下 Mac 菜单栏里的安全帽，就能看到各个项目中 Codex 会话的最新状态。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./Docs/Previews/zh-Hans/team-dark.gif">
  <img src="./Docs/Previews/zh-Hans/team.gif" alt="月球邮局的主会话等你回复，露娜的结果待查看，阿栓、糯米和规划月面邮路的工人正在工作" width="330">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./Docs/Previews/zh-Hans/animals-dark.gif">
  <img src="./Docs/Previews/zh-Hans/animals.gif" alt="同一组会话换成动物角色，分别举起黄牌、绿旗和使用工具" width="330">
</picture>

*口袋工地 1.9.0 · 虚构项目「月球邮局」 · 静态图 [人物](Docs/Previews/zh-Hans/team.png) / [动物](Docs/Previews/zh-Hans/animals.png)*

在 **设置 → 角色 → 动物** 中，把整支队伍换成戴安全帽的橘猫、小狗、兔子、小熊、企鹅和仓鼠。默认使用「人物」。切换时，会话、工种、计时和提醒都保留。

| 状态 | 你会看到什么 |
| --- | --- |
| **等你回复 · Needs Input** | 主会话举起黄色感叹号牌。名字下方显示已等待的时间。请回到 Codex 回答问题。 |
| **待查看 · Ready** | 露娜举起绿色勾旗。她的结果还没读，右侧的本轮耗时已经停止。 |
| **运行中 · Running** | 阿栓在砌砖，糯米在检查，另一位工人在画图。动作代表各自的工种，右侧文字显示实际状态。 |

菜单栏一次只显示一种计数，优先级为 **等你回复 → 待查看 → 运行中**。图里有一条提问和一条未读结果，所以顶部先显示「1 等你」。回复后，如果结果仍未读，就显示「1 待查看」。

## 认识你的工地

- **按 Codex 项目查看。** 当前列表和「查看最近」都显示 Codex 项目名。同一项目下不同目录的会话会归到一起。鼠标悬停在项目名上可以查看列表中涉及的目录。无法确认项目归属时，仍按目录分组。
- **查找会话。** 每个会话保留 Codex 原名。展开主会话，就能看到子代理的昵称和职责。连续输出时，项目和会话不会来回换位。新一轮工作、待回复问题和未读结果会影响排序。
- **在 Codex 中打开。** 安装 Codex 桌面应用后，点击工人所在行进入主会话，点右侧箭头周围的区域展开或收起子代理。只有主会话显示「等你回复」和「待查看」。点击主会话清除本轮「待查看」提醒。子代理只显示「运行中」或「已结束」，点击后返回主会话，不会在口袋工地里主动清除主会话的提醒。
- **右键自定义工人。** 可以单独更换工种、动物或安全帽颜色。动物模式下，「随机更换」会一起换掉工种、动物和帽色。人物和动物的外观分别保存在本机。
- **查看本轮耗时。** 右侧计时包含等待回复的时间。「查看最近」会列出已结束会话最后一轮的耗时。
- **按自己的习惯使用。** 在设置中切换英文或简体中文，选择跟随系统、浅色或深色。可以暂停动画，也支持 macOS 的「减少动态效果」。
- **从 Dock 重新打开。** 运行期间，Dock 图标和菜单栏安全帽会同时显示。点击 Dock 图标可以查看工人列表。如果设置窗口已打开，它会回到前台。

[六种工种](Docs/Previews/occupations.gif) · [已结束与计时](Docs/Previews/zh-Hans/crew.gif) · [深色动图](Docs/Previews/zh-Hans/team-dark.gif) · [设置](Docs/Previews/zh-Hans/settings.png) · [动物设置](Docs/Previews/zh-Hans/settings-animals.png)

## 在 Mac 上使用

[**下载口袋工地 1.9.0（Apple 芯片版 DMG）**](https://github.com/XtraLuck21/pocket-hardhats/releases/download/v1.9.0/PocketHardhats-1.9.0.dmg) · [安装与首次打开](Docs/INSTALL.zh-CN.md) · [版本记录（英文）](Docs/CHANGELOG.md)

需要 macOS 14 或更高版本。先退出旧版，打开安装盘，将应用拖入“应用程序”或个人目录 `~/Applications`。打开后点菜单栏的安全帽，在齿轮菜单的 **Language** 中选择「简体中文」。

本版使用本地临时签名，未经 Apple Developer ID 签名和公证。macOS 可能在首次打开时拦截下载的副本，请先查看安装说明。

### 从源码构建

安装 Xcode 和命令行工具后，在包含 `Package.swift` 的目录执行以下命令。

```sh
Scripts/build.sh --clean
open "dist/Pocket Hardhats.app"
```

## 数据和隐私

口袋工地只读兼容的本机 Codex 元数据，不安装钩子，不通过网络发送会话数据，不保存对话内容。工种和外观偏好保存在本机，用会话标识的哈希值关联。应用最多保留 512 条已查看结果的哈希值，由会话和轮次标识生成。项目和会话名称可能包含私人信息，共享屏幕前请收起弹窗。

**本机接入目前只覆盖部分状态。** 缺少可靠回执时不会标记「待查看」，较早的未读结果可能不在列表中。数据库格式可能变化，短暂的工作阶段、普通文字提问和审批请求可能无法识别。证据不足时显示「未知」。具体请求和最终结果请在 Codex 中确认。本项目由独立开发者制作。

## 开发资料

构建后可在已登录的 macOS 桌面运行 `Scripts/qa.sh`。默认使用合成数据。以下开发资料使用英文。

[项目报告](Docs/PROJECT_REPORT.md) · [状态与动作](Docs/STATUS_MOTION.md) · [本机接入](Docs/INTEGRATION.md) · [质量验证](Docs/QA_V2.md) · [协作实验](Docs/EXPERIMENT_REPORT.md) · [仓库结构](Docs/REPOSITORY.md)

## 许可证

[MIT 许可证](./LICENSE) · 版权所有 © 2026 XL (XtraLuck21)
