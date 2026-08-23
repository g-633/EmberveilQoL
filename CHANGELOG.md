# Changelog

## 0.4.1 — 2026-08-24

### Fixed

- Quest modes now restore reliably after client start;
- improved automatic quest acceptance when an NPC offers a single available quest;
- improved instant quest text reliability;
- improved AutoSellJunk reliability.

## 0.4.0 — 2026-08-24

First public EmberveilQoL release.

### Added

- Quest modes: Off / Instant / Auto accept;
- conservative automatic quest progress and turn-in with Shift manual bypass;
- manual stop for two or more selectable quest rewards;
- grey-item automatic selling with sale-income reporting;
- personal-money AutoRepair with Shift bypass;
- compact `/evqol` settings UI with localized hover descriptions;
- English (`enUS`), Russian (`ruRU`), Spanish — Spain (`esES`), and Simplified Chinese (`zhCN`);
- dynamic locale selector and slash-command locale help;
- locale consistency and release preflight tooling.

### Validation

- Quest modes, grey-item selling, AutoRepair, settings UI, and tooltips reported working in ordinary play;
- all four languages were checked in the live Emberveil UI;
- Simplified Chinese glyph rendering and Spanish compact-layout fit confirmed;
- disabled gameplay features keep no recurring gameplay work.

### Remaining natural quest coverage

- turn-in with zero selectable rewards;
- turn-in with exactly one selectable reward;
- turn-in with two or more selectable rewards;
- Shift-latched manual completed-quest chain.

The multiple-reward path is fail-safe and never automatically selects a reward.
