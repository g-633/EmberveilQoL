# EmberveilQoL

[English](README.md) · [Русский](README.ru-RU.md) · [Español](README.es-ES.md) · **简体中文**

> 理论上，它应该能用。至少计划是这样。

一个为 **Emberveil / Unreal Azeroth** 制作的轻量可选 QoL 插件。它不会替换原有界面，只提供几项实用功能；全新安装时不会自动开启任何游戏自动化功能。

**版本：** `0.4.1` · **Interface：** `11200`
**许可证：** [GPL-3.0-or-later](LICENSE)

## 功能

| 功能 | 说明 |
| --- | --- |
| **任务** | `关闭` — 使用正常任务文本速度，所有操作手动完成。<br>`即时显示` — 立即显示完整任务文本；接受、推进和交付仍由玩家手动完成。<br>`自动接取` — 即时文本 + 自动接受/推进，并在安全情况下自动交付。遇到 2 个或更多可选奖励时始终手动选择；按住 **Shift** 可让当前交互保持手动。 |
| **出售灰色物品** | 打开商人窗口时自动出售灰色品质物品。 |
| **自动修理** | 使用个人金币修理。打开商人时按住 **Shift**，可跳过本次修理。 |
| **设置** | 使用 `/evqol` 打开紧凑设置面板，并提供本地化悬停说明。 |

<p align="center">
  <img src="assets/settings.png" alt="EmberveilQoL 设置界面" width="520">
</p>

## 语言

英语 (`enUS`) · 俄语 (`ruRU`) · 西班牙语—西班牙 (`esES`) · 简体中文 (`zhCN`)

## 安装

将插件放到：

```text
Azeroth/Interface/AddOns/EmberveilQoL/
```

然后正常启动客户端。Emberveil 上更新代码后需要完整重启客户端。

## 命令

```text
/evqol
/evqol status
/evqol locale auto|enUS|esES|ruRU|zhCN
/evqol quest off|instant|auto
/evqol vendor on|off
/evqol repair on|off
```

## 状态

已完成内容和后续计划见 [TODO.zh-CN.md](TODO.zh-CN.md)。

发现错误或异常行为？[请在这里反馈](https://github.com/g-633/EmberveilQoL/issues/new)。
