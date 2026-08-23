# EmberveilQoL

**Read in:** [English](https://github.com/g-633/EmberveilQoL/blob/main/README.md) · [Русский](https://github.com/g-633/EmberveilQoL/blob/main/README.ru-RU.md) · [Español](https://github.com/g-633/EmberveilQoL/blob/main/README.es-ES.md) · [简体中文](https://github.com/g-633/EmberveilQoL/blob/main/README.zh-CN.md)

> It should work. That's the idea.

A small opt-in QoL addon for **Emberveil / Unreal Azeroth**. It keeps the stock UI, adds a few focused helpers, and enables no gameplay automation on a fresh install.

**Version:** `0.4.0` · **Interface:** `11200`
**License:** [GPL-3.0-or-later](LICENSE)

## Features

| Feature | What it does |
| --- | --- |
| **Quests** | `Off` — stock quest text speed and manual actions.<br>`Instant` — the full quest text appears immediately; accepting, progressing, and turning in stay manual.<br>`Auto accept` — instant text plus automatic accept/progress and conservative turn-in. 2+ selectable rewards always stay manual; hold **Shift** to keep the current interaction manual. |
| **Sell grey items** | Sells grey-quality items when a merchant opens. |
| **Auto repair** | Repairs with personal money. Hold **Shift** while opening a merchant to skip it once. |
| **Settings** | Compact `/evqol` panel with localized hover descriptions. |

<p align="center">
  <img src="assets/settings.png" alt="EmberveilQoL settings" width="520">
</p>

## Languages

English (`enUS`) · Russian (`ruRU`) · Spanish — Spain (`esES`) · Simplified Chinese (`zhCN`)

## Install

Place the addon at:

```text
Azeroth/Interface/AddOns/EmberveilQoL/
```

Then start the client normally. Code updates require a full client restart on Emberveil.

## Commands

```text
/evqol
/evqol status
/evqol locale auto|enUS|esES|ruRU|zhCN
/evqol quest off|instant|auto
/evqol vendor on|off
/evqol repair on|off
```

## Status

See [TODO.md](TODO.md) for the completed checklist and planned features.

Found a bug or something behaving strangely? [Open an issue](https://github.com/g-633/EmberveilQoL/issues/new).
