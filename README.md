# UtilSwap

**English** | [中文](README.zh-CN.md) | [한국어](README.ko.md)

Gear set swapping for the World of Warcraft 1.12 client (Turtle WoW and other vanilla servers).
Put on a set (riding, skinning, fishing, resistance, a backup weapon) with one click, and go back to your normal gear with the next.

## Features

- Sets are created and edited in game, by dragging items into a window.
- One button per set on a movable bar; a set that is on is shown greyed out with **ON**.
- Your normal gear is remembered per slot, including enchants, until it is back on.
- Swaps that are not allowed in combat (armor, trinkets) are queued and run when combat ends. Weapon-only sets swap in combat.
- Optional: put a set on automatically while mounted.
- Optional: a set that takes your weapons off instead, and puts them back on the next press.
- On-use trinkets are kept in place, so they don't get an equip cooldown.

## Installation

1. Download the latest version: **Code** > **Download ZIP**.
2. Unzip it and rename the folder `UtilSwap-main` to `UtilSwap`.
3. Move the folder to `World of Warcraft\Interface\AddOns\`. The path should be `Interface\AddOns\UtilSwap\UtilSwap.toc`.
4. Enable UtilSwap in the AddOns list on the character select screen.

## Usage

Type `/us config` to open the settings window.

1. Click **New set** and enter a one-word name, e.g. `ride` or `fishing`.
2. Drag items from your bags or character window onto **Drag items here**. Items stay where they are. You can also type an item name, or a slot name (`hands`, `feet`, `trinket1`, `mainhand`) to add the item you are wearing there.
3. Click an item's icon to use it as the button icon. **X** removes an item.
4. **Wear while mounted**: the set goes on when you mount and off when you dismount.
5. **Take weapons off instead**: the set unequips the selected weapons into your bags.

### Button bar

| Action | Result |
|---|---|
| Left click | Set on / back to normal gear |
| Right click | Back to normal gear |
| **Unlock bar** in `/us config`, then drag | Move the bar |
| **Reset position** in `/us config` | Move the bar to the screen centre |

Key bindings are under **Key Bindings > UtilSwap** (Bar button 1–8, Back to combat gear).

### Commands

| Command | Description |
|---|---|
| `/us config` | Open the settings window |
| `/us` | Show sets and remembered gear |
| `/us <set>` | Toggle a set |
| `/us back` | Back to normal gear |
| `/us new <set>`, `/us delete <set>` | Create or delete a set |
| `/us add <set> <item>`, `/us del <set> <item>` | Add or remove an item (name, link or slot) |
| `/us strip <set> [ranged] [main] [off]` | Make a weapons-off set |
| `/us auto <set>`, `/us auto off` | Set worn while mounted |
| `/us icon <set> [item]` | Choose the button icon |
| `/us bar`, `/us bar reset` | Show/hide or reset the bar |
| `/us reset` | Forget remembered gear |

## Notes

- Settings are saved per character.
- Requires an English game client: mount detection and trinket checks read English tooltip text.
- To use the same item twice in a set (e.g. two identical one-hand weapons), add it twice.

## Development

The tests run outside the game against a mock of the 1.12 API:

```
lua5.1 tests/test.lua
```
