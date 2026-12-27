# bar — bar、dock 和跑步的貓

把 x1 上調好的 Omarchy bar 和 dock 裝到另一台機器。需要 **Omarchy 4.5 以上**。

```bash
git clone https://github.com/AndyWeiBoan/dotfile
cd dotfile/bar
./install.sh
./verify.sh
```

不喜歡就還原：`./install.sh --rollback`

## 會裝什麼

| 項目 | 內容 |
|---|---|
| dock | [rosakodu/omarchy-dock](https://github.com/rosakodu/omarchy-dock)（MIT），加上 `config/rosakodu.dock.patch` |
| 貓 | [omarcat](https://github.com/AndyWeiBoan/omarcat)，閒置會睡覺，點下去是系統面板 |
| 控制中心 | `omarchy-control-center`。下載不到就跳過，其他照裝 |
| bar 排列 | 時鐘在最右邊，中間淨空，沒有 `<` 和 `···` |
| 大小 | 圖示和左邊的工作區數字都比原廠大一點 |

不會裝：App、桌布、dock 上釘的 App、Hyprland 設定、AirDrop。

## dock 的 patch 改了什麼

- 圖示放大；滑鼠到螢幕底部就出現，離開一秒後隱藏。
- App 選單（最左邊的九宮格）右鍵的 **Keep in Dock** 和拖曳到 dock 能用了。上游把
  `dock` 設成 `null`，所以原本沒反應。
- 修正認錯 App：別的 App 用了 `Icon=chromium`，dock 就把它當成 Chromium。

`omarchy plugin update` 會洗掉這些修改，更新後跑一次 `omarchy-plugin-patches` 或
`./install.sh`。

## 要知道的事

- 可以重複執行。第一次執行前的 `shell.json`、`shell.toml` 存在
  `~/.local/state/dotfile-bar/`，還原用的就是這一份。
- `shell.json` 裡腳本不認識的小工具會留在原位。
- 工作區數字沒有大小設定，所以是複製 Omarchy 自己的小工具改兩行。Omarchy 更新後再跑
  一次 `./install.sh`，就會用新版重做。
- omarcat 附的取樣程式是 ARM 版；Intel/AMD 電腦會自動改用 Python 版，功能一樣，記憶體用得多一點。
- omarcat 裡 `runcat` 的圖是 GPL-3.0，見該 repo 的 `ui/frames/NOTICE.md`。
