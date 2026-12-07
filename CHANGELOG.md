# Changelog

## 0.13.0-midnight (2026-12-07)

- Timer colours by seconds left only (yellow, orange, red under a set number of seconds, the same for every aura); the % of duration mode is gone.
- First retail (Midnight, 12.0.7) edition, ported from the Forever edition (release-prep). Same rows, categories and settings.
- Spell lists rebuilt for retail: crowd control, roots, disarms, snares, healing reduction, other debuffs, immunities, defensives, offensives, shields, speed boosts and HoTs (sArena Reloaded, DRList-1.0, the MiniAuras Midnight scan, hand lists checked against the Midnight spell names).
- Big defensives, External defensives and Important buffs are back in the settings: retail sets these tags, Forever did not.
- 13 classes and Midnight specs in the Aura library; retail racials; retail interrupts and lockouts.
- Your own healing reduction (Mortal Wounds...) goes to the My debuffs row again; only crowd control and disarms stay on their side row.
- New debuff category Tethers (enemy plates, spell list): Champion's Spear, all its ids. On the right row by default, with its own colour and priority.
- Spell ranks become "every id of a spell name" (talent and pvp variants).

## Forever edition

## Unreleased (release-prep)

- Hidden: Big defensives, External defensives and Important buffs. Forever never sets these tags, so the switches did nothing.
- Spells page, My debuffs: built from the Aura library (debuffs you put on enemies), no longer only from an imported Warmane list.
- Texts: My debuffs tooltip mentions healing reduction; Profiles page no longer mentions the Warmane import; Enemy buffs page lists what really works.
- Removed the one-off Warmane import and library restore code, and the unused AceConfig, AceGUI and AceDBOptions libraries (only AceDB is used).
- Removed the "Reference icon size" setting (text scaling stays automatic, on a 28 px icon).
- Vindication is on Forever: no longer dropped from My debuffs.
- New README and .pkgmeta for packaging.
- New debuff category "Other debuffs" (enemy plates, spell list): Forbearance and Weakened Soul by default, on the right row out of the box. Any debuff seen on enemies can be moved there from the Aura library, so every enemy debuff now has a category it can go to.
- Aura library: spec tabs per class (right-click, Spec), a Racials group (right-click, Belongs to, Racial; common racials found by name), and "Don't track in the addon": the spell is ignored by every row and listed under Not tracked. Choices can be built into the release (curation.lua).

## 0.12.2-forever (2026-12-03)

- Experiment: `/skpb enemylists` toggles the buff spell lists (immunity, defensive, offensive, shield, speed, other) on enemy plates too, to find out whether the client honours them there.

## 0.12.1-forever (2026-12-03)

- With "My debuffs" on, your own healing reduction (Mortal Strike...) now stays on the row that shows healing reduction, like crowd control and disarms, instead of going to the top row.

## 0.12.0-forever (2026-12-03)

- Spell lists: added Forever auras found in the Aura library and checked against their tooltips. Defensive: Iron Creed, Redoubt, Shieldsworn, Escape Artist. Shield: Divine Aegis, Light's Fury, Jang'thraze. Offensive: Bladestorm (Paladin), Elune's Light, Eureka!. Speed: Speed.
- Aura library now records up to 5000 auras (was 2000).

## 0.11.7-forever (2026-11-23)

- Blocked by default: Spirit Tap (friendly plates; enemy buffs cannot be blocked by spell).

## 0.11.6-forever (2026-11-23)

- Blocked by default: Ogre Dominance.

## 0.11.5-forever (2026-11-23)

- Built-in default blocks (profile defaults): Dark Inspiration. Allowing a default-blocked spell in the Aura library sticks (stored as false).

## 0.11.4-forever (2026-11-23)

- New tag category "Forms and stealth" (both plate types): on Forever the game tags Ghost Wolf, Travel Form, Cat/Bear/Moonkin Form, Shadowform and Stealth with the crowd control tag, so they can be shown on enemy plates. No duration cap.
- Aura library lists buffs carrying that tag.

## 0.11.3-forever (2026-11-22)

- Speed list: Aspect of the Cheetah, Aspect of the Pack and Travel Form added.
- "Hide buffs without a duration" no longer hides the friendly Speed list (Travel Form, Ghost Wolf, Aspects have no duration).

## 0.11.2-forever (2026-11-22)

- `/skpb dump` also reads every aura in the Aura library and every built-in list id (name, tooltip, icon).

## 0.11.1-forever (2026-11-21)

- Aura library: one line per spell, with all its ranks merged ("3 ranks: 1715, 7372, 7373"). Block, Move to and Class apply to every rank.
- Add your own spell adds every rank of the spell, and the list shows one line per spell; Remove removes all ranks.
- "Not checked yet" now says what to do: see the aura once out of combat.

## 0.11.0-forever (2026-11-21)

Fixes from a full code audit:

- Silence auras (Counterspell, Improved Kick, Improved Shield Bash) are crowd control.
- Sliders ignore the mouse wheel, so scrolling a settings page no longer changes them.
- Moving a row no longer builds new frames; frames are rebuilt only when sizes, categories or looks change. The preview reuses its frames.
- Interrupts inside instances no longer risk an error on hidden values.
- "Only my auras" works on a row while My debuffs is on.
- Unused libraries removed (AceGUI, AceConfig, AceDBOptions); the one-off Warmane import is no longer loaded.

## 0.10.x-forever (2026-11-21)

- Spell lists rebuilt from Forever's own spell data (426 auras), Warmane lists dropped.
- No more errors from hidden aura update fields in combat.
- Blocking spells only through the Aura library.

## 0.1.0 to 0.9.1-forever (2026-11-20)

- First port: rows on AuraContainer frames, Warmane settings import, custom settings window, test mode, interrupt lockouts, timer colours by % of the duration, Aura library with class database.
