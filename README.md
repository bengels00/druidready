# DruidReady

A ready check for druids in **World of Warcraft: Forever**. A small window shows, out of combat, what is still missing before the next pull. If everything is fine, it stays hidden.

The addon is only active on druids. It is available in English and German.

## Installation

Copy the `DruidReady` folder to `World of Warcraft\_forever_\Interface\AddOns\` and restart the game. After an update, `/reload` is enough.

## What it checks

### Buffs

| Check | Solo | In a group |
|---|---|---|
| Mark of the Wild | on yourself | on all members |
| Thorns | on yourself | on tanks only |
| "Well Fed" food buff | on yourself | on yourself |
| "Well-Rested" from the Cozy Sleeping Bag | on yourself | on yourself |

- A buff is reported when it is missing or about to run out. "About to run out" means that at most 20% of its duration is left, but never more than 5 minutes.
- If someone already has a higher rank than you can cast, it is only reported once it is gone, because the game does not let you replace it earlier.
- Buffs you have not learned yet are not checked.
- Well-Rested is only reported when it is missing, the sleeping bag is in your bags and off cooldown, and you are below the maximum level. It is not reported in cities and inns, where the bag cannot be used.
- A member counts as a tank if they have the tank role, are assigned as main tank, or were marked with `/druidready tank`.

### Group

- Members who are dead, offline or too far away are listed with their status.
- If you have the healer role and are in a combat form (cat, bear, moonkin), a hint appears.

### Reagent Economy

The Legacy talent Reagent Economy removes the reagent costs of your spells, but it can stop working after a death. A hint then asks you to log in again. It appears in a group, also inside a dungeon, and in cities and inns. The addon notices it only in your normal form, off the mount and with enough mana.

### Shopping hints

These appear while you can still go shopping: in cities and inns, and in a group outside of instances. There are none inside a dungeon.

- **Water:** fewer than 10 drinks in your bags
- **Reagents:** no reagent for Rebirth or for the group buff (Gift of the Wild), each matching the highest rank you know. Not shown if you have the Legacy talent Reagent Economy, which removes the reagent costs.
- **Mana potions:** none in your bags, only in a group

## The window

- **Left-click** a buff icon to cast the buff on that member.
- **Left-click** the sleeping bag icon to unroll the bag. Then choose the place for it.
- **Right-click** the Mark icon to cast Gift of the Wild, if you know it.
- A faded icon means that the target is out of range.
- Drag the window with the left mouse button to move it. Its position is saved.
- The **X** hides it until after the next fight.
- It lists up to 10 members, with the number of further ones below.

### When it stays hidden

- in combat
- while mounted or on a flight path
- while you are dead
- after closing it with the X, until the next fight is over

In cities and inns it only shows shopping hints. You can change this in the options.

### Ready checks

When someone starts a ready check (`/readycheck`) and something is missing, the window appears even if you closed it, are mounted or are in a city. A sound follows about one second later. If nothing is missing, it stays silent. Nothing happens in combat, on a flight path or while you are dead. The addon never answers the ready check for you.

## Commands

`/dready` is short for `/druidready`.

| Command | Effect |
|---|---|
| `/druidready` | opens the options |
| `/druidready show` | forces the window on; enter it again to switch back |
| `/druidready tank` | marks your target as a tank or removes the mark; lasts until the next `/reload` or logout |
| `/druidready reset` | resets the window position |
| `/druidready status` | prints diagnostics to the chat |

The commands are not available in combat.

## Options

All checks and hints are on by default. Hover over an option to see what it does.

- **My own buffs when solo:** your own Mark and Thorns when you are not in a group
- **Only shopping in cities:** in cities and inns, only show what to buy
- **Thorns on tanks:** Thorns on tanks in a group
- **My food buff:** your own food buff
- **Sleeping bag buff:** Well-Rested, if you carry the Cozy Sleeping Bag
- **Reagents:** reagents for Rebirth and the group buff
- **Water and mana potions:** water and mana potions before the dungeon
- **Ready check sound:** play a sound on a ready check if something is missing
- **Always show the window:** a button that does the same as `/druidready show`
- **Background transparency:** from 0% (solid) to 100% (invisible) in steps of 5, 15% by default. Text, icons and border stay visible. With the button above you can see the window while you adjust it.
- **Simulate the window:** a button that fills the window with made-up examples, for instance for screenshots: solo, in a group and while shopping. Each click shows the next one, the last click ends the simulation. The X, a fight and a ready check also end it. The icons do nothing when clicked.

## Known limitations

- The addon shows nothing in combat. Forever heavily restricts addon access to combat data.
- Food buffs are recognized by the name "Well Fed". The addon cannot tell which bonus the food gives.
- If the addon cannot read a member's buffs, it does not report them as missing.

## Development

The tests run the addon outside the game, against a small imitation of the client in `tests/wow.lua`. They need Lua 5.1, the version the game uses:

```
lua tests/run.lua
```

GitHub also runs them for every pull request and every push to `main`.

They check the logic, not how the window looks. Changes still need a look in the game. The `tests` folder is not needed to play.

### Releases

1. Set the new version in `DruidReady.toc` and add a section for it to `CHANGELOG.md`.
2. Merge into `main` and test it in the game.
3. Push a tag for that commit, for example `v0.1.7`.

GitHub then runs the tests, builds the ZIP file, uploads it to CurseForge and then creates the GitHub release. It stops if the tag, the TOC file and the changelog disagree. The upload to CurseForge needs an API token in the repository secret `CF_API_TOKEN`.

## License

[MIT](LICENSE), Copyright (c) 2026 Björn Engels
