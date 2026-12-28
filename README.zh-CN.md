# UtilSwap

[English](README.md) | **中文** | [한국어](README.ko.md)

适用于魔兽世界 1.12 客户端（Turtle WoW 等怀旧服）的换装插件。
点一下换上一套装备（骑马、剥皮、钓鱼、抗性、备用武器），再点一下换回原来的装备。

## 功能

- 在游戏里建立和编辑套装，把物品拖进窗口即可。
- 每个套装在可移动的按钮条上有一个按钮；已换上的套装显示为灰色并标 **ON**。
- 按部位记住原来的装备（包括附魔），直到换回为止。
- 战斗中不能换的部位（护甲、饰品）会排队，脱战后自动换。只有武器的套装战斗中直接换。
- 可选：上马时自动换上某个套装。
- 可选：套装改为卸下武器，再按一次穿回。
- 有主动效果的饰品保持不动，不会进入装备冷却。

## 安装

1. 下载最新版本：**Code** > **Download ZIP**。
2. 解压，把文件夹 `UtilSwap-main` 改名为 `UtilSwap`。
3. 把文件夹放到 `World of Warcraft\Interface\AddOns\`，路径应为 `Interface\AddOns\UtilSwap\UtilSwap.toc`。
4. 在角色选择界面的插件列表中启用 UtilSwap。

## 使用

输入 `/us config` 打开设置窗口（游戏内界面为英文）。

1. 点击 **New set**，输入一个英文单词作为名字，例如 `ride`、`fishing`。
2. 把物品从背包或角色界面拖到 **Drag items here**，物品不会被移动。也可以输入物品名，或部位名（`hands`、`feet`、`trinket1`、`mainhand`）来加入该部位当前穿着的物品。
3. 点击物品图标，将其设为按钮图标。**X** 删除物品。
4. **Wear while mounted**：上马时换上该套装，下马时换回。
5. **Take weapons off instead**：该套装改为把所选武器卸到背包。

### 按钮条

| 操作 | 效果 |
|---|---|
| 左键 | 换上套装 / 换回原装备 |
| 右键 | 换回原装备 |
| 在 `/us config` 勾选 **Unlock bar** 后拖动 | 移动按钮条 |
| `/us config` 中的 **Reset position** | 按钮条回到屏幕中央 |

快捷键在 **按键设置 > UtilSwap**（Bar button 1–8、Back to combat gear）。

### 命令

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
| `/us reset` | 清除记住的装备 |

## 说明

- 设置按角色分别保存。
- 需要英文客户端：上马检测和饰品判断读取的是英文提示文字。
- 同一套装里需要两件相同物品（例如两把相同的单手武器）时，加入两次即可。
