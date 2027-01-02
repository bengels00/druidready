# Changelog

All notable changes to DruidReady, newest version first.

## 0.1.9 – 2027-01-02

### Added
- Hint when the Legacy talent Reagent Economy has stopped working, which can happen after a death. Logging in again restores it.

### Changed
- Missing reagents are no longer reported if you have the Legacy talent Reagent Economy, because your spells do not need them.

## 0.1.8 – 2026-12-30

### Added
- Hint when you carry the Cozy Sleeping Bag and its Well-Rested buff is missing. Click its icon to unroll the bag. Can be turned off.
- The food buff hint has an icon.
- Button in the options that shows made-up examples in the window.
- `/druidready status` shows why the game hides buffs from the addon.

### Fixed
- Mark of the Wild and Thorns of a higher rank than your own are no longer reported when they are about to run out, because the game does not let you replace them. They are reported once they are gone.

## 0.1.7 – 2026-12-28

### Changed
- The option names are shorter, so the options menu no longer cuts them off. Hover over an option to see the details.

## 0.1.6 – 2026-12-27

### Added
- The transparency of the window background can be adjusted in the options.
- Button in the options that turns the window on and off, like `/druidready show`.

### Changed
- The food buff hint and option no longer mention the experience bonus, because there are several useful food buffs.
- The food buff is now also checked at the maximum level.

## 0.1.5 – 2026-12-26

### Added
- Hint when your own food buff (+5% experience) is missing or about to end: solo, in a group and in dungeons. Can be turned off.
- `/druidready status` also shows the food buff.

## 0.1.4 – 2026-12-26

### Added
- Your own Thorns are checked when you are not in a group.

### Changed
- The option for your own Mark now also covers your own Thorns. The Thorns option for tanks was renamed accordingly.

## 0.1.3 – 2026-12-26

### Added
- On a ready check, the window comes back if something is missing, even after you closed it.
- A sound plays along with it. Can be turned off.

## 0.1.2 – 2026-12-25

### Changed
- Shopping hints (water, reagents, mana potions) appear before the dungeon instead of inside it: in cities, in inns and in a group outside of instances.
- The water warning appears below 10 drinks instead of 5.

## 0.1.1 – 2026-12-25

### Removed
- Mana display.

## 0.1.0 – 2026-12-25

### Added
- First version: checks Mark of the Wild, Thorns on tanks, reagents, water and mana potions, with hints about dead, offline or distant members and about being in the wrong form.
- Buffs can be cast by clicking in the window.
