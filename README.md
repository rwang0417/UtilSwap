# UtilSwap

[English](#english) | [中文](#中文) | [한국어](#한국어)

## English

Gear set swapping for the World of Warcraft 1.12 client (Turtle WoW and other vanilla servers).
Put on a set (riding, skinning, fishing, resistance, a backup weapon) with one click, and go back to your normal gear with the next.

### Features

- Sets are created and edited in game, by dragging items into a window.
- One button per set on a movable bar; a set that is on is shown greyed out with **ON**.
- Your normal gear is remembered per slot, including enchants, until it is back on.
- Swaps that are not allowed in combat (armor, trinkets) are queued and run when combat ends. Weapon-only sets swap in combat.
- Optional: put a set on automatically while mounted.
- Optional: a set that takes your weapons off instead, and puts them back on the next press.
- On-use trinkets are kept in place, so they don't get an equip cooldown.

### Installation

1. Download the latest version: **Code** > **Download ZIP**.
2. Unzip it and rename the folder `UtilSwap-main` to `UtilSwap`.
3. Move the folder to `World of Warcraft\Interface\AddOns\`. The path should be `Interface\AddOns\UtilSwap\UtilSwap.toc`.
4. Enable UtilSwap in the AddOns list on the character select screen.

### Usage

Type `/us config` to open the settings window.

1. Click **New set** and enter a one-word name, e.g. `ride` or `fishing`.
2. Drag items from your bags or character window onto **Drag items here**. Items stay where they are. You can also type an item name, or a slot name (`hands`, `feet`, `trinket1`, `mainhand`) to add the item you are wearing there.
3. Click an item's icon to use it as the button icon. **X** removes an item.
4. **Wear while mounted**: the set goes on when you mount and off when you dismount.
5. **Take weapons off instead**: the set unequips the selected weapons into your bags.

#### Button bar

| Action | Result |
|---|---|
| Left click | Set on / back to normal gear |
| Right click | Back to normal gear |
| **Unlock bar** in `/us config`, then drag | Move the bar |
| **Reset position** in `/us config` | Move the bar to the screen centre |

Key bindings are under **Key Bindings > UtilSwap** (Bar button 1–8, Back to combat gear).

#### Commands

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
| `/us messages on`, `/us messages off` | Chat line for every swap (off by default; problems are always shown). Also **Swap messages** in `/us config` |
| `/us reset` | Forget remembered gear |

### Notes

- Settings are saved per character.
- Requires an English game client: mount detection and trinket checks read English tooltip text.
- To use the same item twice in a set (e.g. two identical one-hand weapons), add it twice.

### Development

The tests run outside the game against a mock of the 1.12 API:

```
lua5.1 tests/test.lua
```

---

## 中文

适用于魔兽世界 1.12 客户端（Turtle WoW 等怀旧服）的换装插件。
点一下换上一套装备（骑马、剥皮、钓鱼、抗性、备用武器），再点一下换回原来的装备。

### 功能

- 在游戏里建立和编辑套装，把物品拖进窗口即可。
- 每个套装在可移动的按钮条上有一个按钮；已换上的套装显示为灰色并标 **ON**。
- 按部位记住原来的装备（包括附魔），直到换回为止。
- 战斗中不能换的部位（护甲、饰品）会排队，脱战后自动换。只有武器的套装战斗中直接换。
- 可选：上马时自动换上某个套装。
- 可选：套装改为卸下武器，再按一次穿回。
- 有主动效果的饰品保持不动，不会进入装备冷却。

### 安装

1. 下载最新版本：**Code** > **Download ZIP**。
2. 解压，把文件夹 `UtilSwap-main` 改名为 `UtilSwap`。
3. 把文件夹放到 `World of Warcraft\Interface\AddOns\`，路径应为 `Interface\AddOns\UtilSwap\UtilSwap.toc`。
4. 在角色选择界面的插件列表中启用 UtilSwap。

### 使用

输入 `/us config` 打开设置窗口（游戏内界面为英文）。

1. 点击 **New set**，输入一个英文单词作为名字，例如 `ride`、`fishing`。
2. 把物品从背包或角色界面拖到 **Drag items here**，物品不会被移动。也可以输入物品名，或部位名（`hands`、`feet`、`trinket1`、`mainhand`）来加入该部位当前穿着的物品。
3. 点击物品图标，将其设为按钮图标。**X** 删除物品。
4. **Wear while mounted**：上马时换上该套装，下马时换回。
5. **Take weapons off instead**：该套装改为把所选武器卸到背包。

#### 按钮条

| 操作 | 效果 |
|---|---|
| 左键 | 换上套装 / 换回原装备 |
| 右键 | 换回原装备 |
| 在 `/us config` 勾选 **Unlock bar** 后拖动 | 移动按钮条 |
| `/us config` 中的 **Reset position** | 按钮条回到屏幕中央 |

快捷键在 **按键设置 > UtilSwap**（Bar button 1–8、Back to combat gear）。

#### 命令

| 命令 | 说明 |
|---|---|
| `/us config` | 打开设置窗口 |
| `/us` | 显示套装和记住的装备 |
| `/us <套装>` | 切换套装 |
| `/us back` | 换回原装备 |
| `/us new <套装>`、`/us delete <套装>` | 新建或删除套装 |
| `/us add <套装> <物品>`、`/us del <套装> <物品>` | 加入或删除物品（名字、链接或部位） |
| `/us strip <套装> [ranged] [main] [off]` | 设为卸武器套装 |
| `/us auto <套装>`、`/us auto off` | 设置上马时换上的套装 |
| `/us icon <套装> [物品]` | 设置按钮图标 |
| `/us bar`、`/us bar reset` | 显示/隐藏或重置按钮条 |
| `/us messages on`、`/us messages off` | 每次换装都在聊天框提示（默认关闭；出问题时总会提示）。也可在 `/us config` 勾选 **Swap messages** |
| `/us reset` | 清除记住的装备 |

### 说明

- 设置按角色分别保存。
- 需要英文客户端：上马检测和饰品判断读取的是英文提示文字。
- 同一套装里需要两件相同物品（例如两把相同的单手武器）时，加入两次即可。

---

## 한국어

월드 오브 워크래프트 1.12 클라이언트(Turtle WoW 등 클래식 서버)용 장비 세트 교체 애드온입니다.
클릭 한 번으로 세트(탈것, 무두질, 낚시, 저항, 예비 무기)를 착용하고, 다시 클릭하면 원래 장비로 돌아갑니다.

### 기능

- 게임 안에서 창에 아이템을 끌어다 놓아 세트를 만들고 편집합니다.
- 이동 가능한 버튼 바에 세트마다 버튼이 하나씩 있으며, 착용 중인 세트는 회색으로 **ON** 이 표시됩니다.
- 원래 장비를 부위별로(마법부여 포함) 기억하고, 다시 착용할 때까지 유지합니다.
- 전투 중 바꿀 수 없는 부위(방어구, 장신구)는 대기했다가 전투가 끝나면 바뀝니다. 무기만 있는 세트는 전투 중에도 바뀝니다.
- 선택: 탈것에 타면 세트를 자동으로 착용합니다.
- 선택: 무기를 벗는 세트로 만들고, 다시 누르면 다시 착용합니다.
- 사용 효과가 있는 장신구는 그대로 두어 착용 대기시간이 생기지 않습니다.

### 설치

1. 최신 버전을 받으세요: **Code** > **Download ZIP**.
2. 압축을 풀고 `UtilSwap-main` 폴더 이름을 `UtilSwap` 으로 바꾸세요.
3. 폴더를 `World of Warcraft\Interface\AddOns\` 로 옮기세요. 경로는 `Interface\AddOns\UtilSwap\UtilSwap.toc` 가 되어야 합니다.
4. 캐릭터 선택 화면의 애드온 목록에서 UtilSwap 을 켜세요.

### 사용법

`/us config` 를 입력하면 설정 창이 열립니다 (게임 내 화면은 영어입니다).

1. **New set** 을 누르고 영어 한 단어로 이름을 입력하세요. 예: `ride`, `fishing`.
2. 가방이나 캐릭터 창의 아이템을 **Drag items here** 로 끌어다 놓으세요. 아이템은 움직이지 않습니다. 아이템 이름을 입력하거나, 부위 이름(`hands`, `feet`, `trinket1`, `mainhand`)을 입력하면 그 부위에 착용 중인 아이템이 추가됩니다.
3. 아이템 아이콘을 누르면 버튼 아이콘으로 쓰입니다. **X** 는 아이템을 삭제합니다.
4. **Wear while mounted**: 탈것에 타면 세트를 착용하고, 내리면 원래대로 돌아갑니다.
5. **Take weapons off instead**: 선택한 무기를 가방에 넣는 세트가 됩니다.

#### 버튼 바

| 동작 | 결과 |
|---|---|
| 왼쪽 클릭 | 세트 착용 / 원래 장비로 |
| 오른쪽 클릭 | 원래 장비로 |
| `/us config` 에서 **Unlock bar** 체크 후 끌기 | 버튼 바 이동 |
| `/us config` 의 **Reset position** | 버튼 바를 화면 가운데로 |

단축키는 **단축키 설정 > UtilSwap** 에 있습니다 (Bar button 1–8, Back to combat gear).

#### 명령어

| 명령어 | 설명 |
|---|---|
| `/us config` | 설정 창 열기 |
| `/us` | 세트와 기억한 장비 보기 |
| `/us <세트>` | 세트 켜기/끄기 |
| `/us back` | 원래 장비로 |
| `/us new <세트>`, `/us delete <세트>` | 세트 만들기 / 삭제 |
| `/us add <세트> <아이템>`, `/us del <세트> <아이템>` | 아이템 추가 / 삭제 (이름, 링크, 부위) |
| `/us strip <세트> [ranged] [main] [off]` | 무기 벗기 세트로 만들기 |
| `/us auto <세트>`, `/us auto off` | 탈것 탈 때 착용할 세트 |
| `/us icon <세트> [아이템]` | 버튼 아이콘 지정 |
| `/us bar`, `/us bar reset` | 버튼 바 표시/숨기기, 위치 초기화 |
| `/us messages on`, `/us messages off` | 교체할 때마다 채팅 메시지 표시 (기본 꺼짐; 문제가 생기면 항상 표시). `/us config` 의 **Swap messages** 로도 설정 |
| `/us reset` | 기억한 장비 지우기 |

### 참고

- 설정은 캐릭터마다 저장됩니다.
- 영어 게임 클라이언트가 필요합니다. 탈것 감지와 장신구 판단이 영어 툴팁 문구를 읽습니다.
- 한 세트에 같은 아이템이 두 개 필요하면 (예: 같은 한손 무기 두 개) 두 번 추가하세요.
