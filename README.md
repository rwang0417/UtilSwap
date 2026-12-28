# UtilSwap

One click to put on a gear set (riding, skinning, fishing, fire resistance, a backup weapon...) and one click to go back to the gear you had on.
For the WoW 1.12 client (vanilla: Turtle WoW, OctoWoW and similar servers).

[中文说明](#中文说明) · [한국어 설명](#한국어-설명)

## Install

1. Unzip and put the **`UtilSwap`** folder into `World of Warcraft\Interface\AddOns\`. Inside it you should see `UtilSwap.toc`.
   - Got the zip from a friend: the folder inside is already called `UtilSwap`, just copy it.
   - Downloaded from GitHub (green **Code** button > **Download ZIP**): the folder is called `UtilSwap-main`; rename it to `UtilSwap`.
2. Start the game and tick UtilSwap in the AddOns list on the character screen.

## Set up

Type **`/us config`** in game.

1. **New set**: give it a one-word name, e.g. `ride`, `skin`, `fishing`.
2. **Drag items** from your bags or character window onto the green box. The item stays where it was; the set just remembers it. You can also type an item name, or a slot (`hands`, `feet`, `trinket1`, `mainhand`) to add what you wear there now.
3. Click an item's icon to use it as the button icon. **X** removes an item.
4. Optional: **Wear while mounted** puts the set on when you mount and back off when you dismount.
5. Optional: **Take weapons off instead** makes a set that puts your weapons in your bags (bosses that break weapons) and back on with the next press.

## The button bar

One button per set.

- **Left click**: set on. Click again: back to your normal gear. A set that is on is greyed with a green **ON**.
- **Right click**: back to your normal gear.
- **Move it**: tick **Unlock bar** in `/us config` and drag it, then untick to lock. (Alt + drag also works.) **Reset position** puts it back in the middle of the screen.
- Key bindings: Esc > Key Bindings > **UtilSwap** ("Bar button 1-8", "Back to combat gear").
- Macros: `/us <set>`, `/us back`.

## Good to know

- Your normal gear (with enchants) is remembered when a set goes on, and only forgotten once it is back on.
- Armor and trinkets can't be changed in combat: the swap waits (button turns yellow) and happens when combat ends. Weapon-only sets swap in combat.
- A trinket with a "Use:" effect is kept, the other one is swapped, so your on-use trinket gets no 30 s cooldown.
- Two of the same item (e.g. two one-hand weapons): add it twice.
- Settings are per character. If the remembered gear gets mixed up: `/us reset`.
- Needs an English game client (mount detection and trinket checks read English tooltip text).

Commands: `/us config`, `/us` (status), `/us <set>`, `/us back`, `/us new <set>`, `/us delete <set>`, `/us add <set> <item>`, `/us del <set> <item>`, `/us strip <set>`, `/us auto <set>|off`, `/us icon <set> [item]`, `/us bar`, `/us reset`.

---

## 中文说明

一键换上一套装备（骑马、剥皮、钓鱼、抗性、备用武器……），再按一下换回原来的装备。

### 安装

1. 解压后把 **`UtilSwap`** 文件夹放进 `World of Warcraft\Interface\AddOns\`，打开后能看到 `UtilSwap.toc` 就对了。
   - 朋友发的压缩包：里面的文件夹已经叫 `UtilSwap`，直接复制进去。
   - 从 GitHub 下载（绿色 **Code** 按钮 > **Download ZIP**）：文件夹叫 `UtilSwap-main`，要改名成 `UtilSwap`。
2. 进游戏，在角色选择界面的插件列表里勾上 UtilSwap。

### 设置

游戏里输入 **`/us config`**。

1. **New set**：起一个英文单词的名字，比如 `ride`、`skin`、`fishing`。
2. 把物品从背包或角色界面**拖到绿色框**里。物品不会动，套装只是记住它。也可以输入物品名，或部位名（`hands`、`feet`、`trinket1`、`mainhand`）加入你现在那个部位穿的东西。
3. 点物品前面的图标，就用它做按钮图标。**X** 删除物品。
4. 可选：**Wear while mounted**，上马自动换上，下马换回。
5. 可选：**Take weapons off instead**，按一下把武器放进包里，再按一下穿回（对付会打坏武器的 Boss）。

### 按钮条

每个套装一个按钮。

- **左键**：换上；再点一下换回原来的装备。开着的套装按钮变灰并显示绿色 **ON**。
- **右键**：换回原来的装备。
- **移动**：在 `/us config` 里勾 **Unlock bar**，直接拖，拖好再取消勾选锁住（按住 Alt 拖也行）。**Reset position** 放回屏幕中间。
- 快捷键：Esc > 按键设置 > **UtilSwap**（"Bar button 1-8"、"Back to combat gear"）。
- 宏：`/us 套装名`、`/us back`。

### 注意

- 换上套装时会记住原来的装备（包括附魔），穿回去之后才忘掉。
- 战斗中不能换护甲和饰品：会等到脱战再换（按钮变黄）。只有武器的套装战斗中直接换。
- 有"Use:"效果的饰品会保留，换掉另一个，不会进 30 秒冷却。
- 两件同名物品（比如两把单手武器）：加两次。
- 设置按角色保存。记录乱了用 `/us reset`。
- 需要英文客户端（上马检测和饰品判断读英文提示文字）。

---

## 한국어 설명

버튼 한 번으로 장비 세트(탈것, 무두질, 낚시, 저항, 예비 무기 등)를 착용하고, 다시 누르면 원래 장비로 돌아갑니다.
게임 안의 화면은 영어입니다.

### 설치

1. 압축을 풀고 **`UtilSwap`** 폴더를 `World of Warcraft\Interface\AddOns\` 안에 넣으세요. 폴더 안에 `UtilSwap.toc` 가 보이면 맞습니다.
   - 친구에게 받은 압축 파일: 안의 폴더 이름이 이미 `UtilSwap` 이므로 그대로 복사하면 됩니다.
   - GitHub 에서 받은 경우 (초록색 **Code** 버튼 > **Download ZIP**): 폴더 이름이 `UtilSwap-main` 이니 `UtilSwap` 으로 바꾸세요.
2. 게임을 켜고 캐릭터 선택 화면의 애드온(AddOns) 목록에서 UtilSwap 을 체크하세요.

### 설정

게임에서 **`/us config`** 를 입력하세요.

1. **New set**: 영어 한 단어로 이름을 정하세요. 예: `ride`, `skin`, `fishing`.
2. 가방이나 캐릭터 창에서 아이템을 **초록색 칸으로 끌어다 놓으세요**. 아이템은 그 자리에 그대로 있고, 세트가 기억만 합니다. 아이템 이름을 입력하거나, 부위 이름(`hands`, `feet`, `trinket1`, `mainhand`)을 입력하면 지금 그 부위에 입은 아이템이 추가됩니다.
3. 아이템 앞의 아이콘을 누르면 그 아이콘이 버튼 아이콘이 됩니다. **X** 는 아이템 삭제입니다.
4. 선택: **Wear while mounted** 를 체크하면 탈것에 타면 자동으로 착용하고, 내리면 원래대로 돌아갑니다.
5. 선택: **Take weapons off instead** 를 체크하면 한 번 누를 때 무기를 가방에 넣고, 다시 누르면 다시 착용합니다 (무기를 부수는 보스용).

### 버튼 바

세트마다 버튼이 하나씩 생깁니다.

- **왼쪽 클릭**: 세트 착용. 다시 누르면 원래 장비로. 켜진 세트는 회색이 되고 초록색 **ON** 이 표시됩니다.
- **오른쪽 클릭**: 원래 장비로.
- **위치 옮기기**: `/us config` 에서 **Unlock bar** 를 체크하고 끌어서 옮긴 뒤, 체크를 풀어 고정하세요 (Alt 를 누른 채 끌어도 됩니다). **Reset position** 은 화면 가운데로 되돌립니다.
- 단축키: Esc > 단축키 설정(Key Bindings) > **UtilSwap** ("Bar button 1-8", "Back to combat gear").
- 매크로: `/us 세트이름`, `/us back`.

### 알아두기

- 세트를 착용할 때 원래 장비(마법부여 포함)를 기억하고, 다시 입은 뒤에야 잊습니다.
- 전투 중에는 방어구와 장신구를 바꿀 수 없습니다. 전투가 끝나면 바뀝니다 (버튼이 노란색). 무기만 있는 세트는 전투 중에도 바뀝니다.
- "Use:" 효과가 있는 장신구는 그대로 두고 다른 쪽을 바꾸므로, 사용 효과 장신구에 30초 대기시간이 생기지 않습니다.
- 같은 아이템 두 개 (예: 한손 무기 두 개): 두 번 추가하세요.
- 설정은 캐릭터마다 저장됩니다. 기억한 장비가 꼬이면 `/us reset`.
- 영어 게임 클라이언트가 필요합니다 (탈것 감지와 장신구 판단이 영어 툴팁 문구를 읽습니다).
