# dotfile — 把 Omarchy 弄成我的樣子

一台剛裝好的 [Omarchy](https://omarchy.org)（**4.5 以上**），照下面做就會有：
macOS 風格的 bar、dock、圖示、Spotlight、Launchpad 和 Mission Control。

在 Omarchy 桌面裡開終端機，從上往下做。

## 1. 更新，下載這個 repo

```bash
omarchy-update
mkdir -p ~/dev && cd ~/dev
git clone https://github.com/AndyWeiBoan/dotfile
cd dotfile
```

## 2. 裝 Spotlight、Launchpad、Mission Control

```bash
./spotlight/install.sh
omarchy plugin add https://github.com/AndyWeiBoan/omarchy-launchpad --enable
omarchy plugin add https://github.com/AndyWeiBoan/omarchy-mission-control --enable
```

Launchpad 要在下一步之前裝，圖示才會一起放好。

## 3. 裝 bar、dock、圖示、貓

```bash
./bar/install.sh
./bar/verify.sh
```

畫面會閃一下，等幾秒再跑 `verify.sh`。最後看到 `All good.` 就對了。

## 4. 加快捷鍵和毛玻璃

外掛不能自己設定快捷鍵，要寫進 Hyprland 設定。整段貼上，**只貼一次**：

```bash
cat spotlight/config/bindings-snippet.lua >> ~/.config/hypr/bindings.lua
cat >> ~/.config/hypr/bindings.lua <<'LUA'

o.bind("SUPER + A", "Launchpad", "omarchy-shell shell toggle io.github.andyweiboan.launchpad '{}'")
o.bind("CTRL + UP", "Mission Control", "omarchy-shell shell toggle io.github.andyweiboan.missioncontrol '{}'")
o.bind("CTRL + DOWN", "Close Mission Control", "omarchy-shell shell hide io.github.andyweiboan.missioncontrol")
LUA

cat spotlight/config/looknfeel-snippet.lua \
    ~/.config/omarchy/plugins/io.github.andyweiboan.launchpad/install/looknfeel.lua >> ~/.config/hypr/looknfeel.lua
cat >> ~/.config/hypr/looknfeel.lua <<'LUA'

hl.config({ decoration = { blur = { enabled = true } } })
LUA

hyprctl reload && hyprctl configerrors
```

| 按鍵 | 動作 |
|---|---|
| `SUPER+SPACE` | Spotlight |
| `ALT+SPACE` | Omarchy 選單（原本在 `SUPER+SPACE`） |
| `SUPER+A` | Launchpad |
| `CTRL+↑` / `CTRL+↓` | 打開／關閉 Mission Control |

要觸控板手勢的話再貼這段，然後**登出再登入**（手勢只 reload 不可靠）：

```bash
cat ~/.config/omarchy/plugins/io.github.andyweiboan.{launchpad,missioncontrol}/install/gestures.lua >> ~/.config/hypr/input.lua
```

## 5. 看需要再裝

| 資料夾 | 內容 | 安裝 |
|---|---|---|
| [`nvim`](nvim/README.md) | Neovim 寫 C# | `./nvim/install.sh` |
| [`vpn`](vpn/README.md) | Fortinet VPN 一鍵開關，連線設定要自己填 | `./vpn/install.sh` |
| [`hyprbar`](hyprbar/README.md) | 視窗標題列的紅綠燈按鈕。我自己已經不用了 | `./hyprbar/install.sh` |

AirDrop 用的是 [Omdrop](https://github.com/netmojo-systems/omdrop-plugin)，要照它的說明挑適合你
Wi-Fi 網卡的版本。裝好後再跑一次 `./bar/install.sh`，圖示就會換成 AirDrop 的樣子。

## 更新之後

更新 Omarchy 或外掛後，dock 和 Spotlight 的修改可能會不見。在 `~/dev/dotfile` 再跑一次就會補回來：

```bash
./spotlight/install.sh
./bar/install.sh
```

外掛的新版和我的修改合不起來時，腳本會自動退回我測試過的版本。Spotlight 目前就是這樣。

## 還原

- bar、dock、圖示、貓：`./bar/install.sh --rollback`
- 其他外掛：`omarchy plugin remove <id>`，`omarchy plugin list` 可以看到 id
- 快捷鍵：刪掉第 4 步加進 `~/.config/hypr/` 的那幾段

## 這裡沒有的

- 控制中心（還沒上傳，安裝時會自動跳過）
- 桌布、螢幕縮放、游標、捲動速度等個人設定，紀錄在 [INVENTORY.md](INVENTORY.md)（2026-09 盤點，部分已過時）
- [`launchpad`](launchpad/) 和 [`mission-control`](mission-control/) 兩個資料夾是舊版和開發筆記，
  請用第 2 步的外掛版
