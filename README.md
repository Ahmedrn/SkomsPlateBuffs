# Skom's Plate Buffs (retail / Midnight edition)

Shows the auras that matter around nameplates, in rows you set up yourself: cooldowns on the left, crowd control on the right, your own debuffs on top, and up to five extra rows above the plate. Made for retail World of Warcraft (Midnight). Ported from the Forever edition.

## What it shows

- **Enemy debuffs** by spell list: crowd control, roots, snares, disarms, healing reduction, and your own debuffs. The lists are built from retail aura data (sArena Reloaded, DRList, the MiniAuras Midnight scan).
- **Enemy buffs**: in combat the game hides which buff an enemy has, so these use what the game still tells addons: its big defensive, external defensive and important tags, short buffs (up to a length you choose) and any other aura.
- **Friendly buffs** by spell list: immunities, defensives, offensives, shields, speed boosts and HoTs.
- **Interrupt lockouts** when an enemy's cast is interrupted, with your own kicks recognised.
- **Aura library**: every aura the addon has seen on a nameplate, by class, with a switch to block it and a right-click menu to move it to another category.

## Commands

- `/skpb` opens the settings.
- `/skpb test` shows sample auras on your target so you can place the rows.

## Limits on Midnight

In combat the client hides aura spell ids from addons and the combat log is not available, so the rows are drawn by the client's own aura frames and can only filter by what the client allows. The settings only offer what really works.
