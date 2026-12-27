# Zicox CPCL Driver for macOS — CC4 · CC2 · CC3 · M35 · HDT334

[English](#english) | [中文](#中文)

### Branches / 分支

| Branch / 分支 | Printers / 打印机 | Status / 状态 |
|---|---|---|
| [`main`](https://github.com/DynastyKids/zicox-cpcl-macintosh/tree/main) | CC4 (4″) | Tested on a real printer / 已真机测试 |
| [**`untested`**](https://github.com/DynastyKids/zicox-cpcl-macintosh/tree/untested) ← you are here / 当前分支 | CC4 (4″), CC2 (2″), CC3 (3″), M35 (3″), HDT334 (4″) | Same driver approach, **not tested on real printers** / 相同驱动方案，**未经真机测试** |

Switch branches / 切换分支：
```bash
git checkout main        # tested CC4-only driver / 已测试的 CC4 驱动
git checkout untested    # all models (this branch) / 全部型号（本分支）
```

> ⚠️ **Untested branch.** Only the **CC4** has been tested on a real printer. CC2, CC3, M35 and HDT334 use
> the same driver approach, but their print-head and paper widths below are typical values for their class,
> not vendor data. CC4 output on this branch is byte-for-byte identical to `main`. Please report results.
>
> ⚠️ **未测试分支。** 只有 **CC4** 经过真机测试。CC2、CC3、M35、HDT334 采用相同的驱动方案，但下表中的打印头
> 和纸宽是同类机型的常见值，并非厂商资料。本分支的 CC4 输出与 `main` 逐字节一致。欢迎反馈测试结果。

### Models / 型号

| Model / 型号 | Class / 类别 | Print head / 打印头 | Max paper / 最大纸宽 | Default size / 默认尺寸 | Tested / 测试 |
|---|---|---|---|---|---|
| CC4 | 4″ | 104 mm (832 dots/点) | 104 mm | `Roll100mm` (4″) | ✅ |
| HDT334 | 4″ | 104 mm (832 dots/点) | 104 mm | `Roll100mm` (4″) | ❌ |
| CC3 | 3″ | 72 mm (576 dots/点) | 80 mm | `Roll75mm` (3″) | ❌ |
| M35 | 3″ | 72 mm (576 dots/点) | 80 mm | `Roll75mm` (3″) | ❌ |
| CC2 | 2″ | 48 mm (384 dots/点) | 58 mm | `Roll50mm` (2″) | ❌ |

Paper sizes per model (special sizes first, then width-only continuous rolls) / 各型号纸张尺寸（先特殊尺寸，后按宽度区分的连续纸）：

| Model / 型号 | Special sizes (W × H mm) / 特殊尺寸（宽 × 高 mm） | Continuous rolls (width) / 连续纸（宽度） |
|---|---|---|
| CC4, HDT334 | 40×30, then widths 50–100 (10 mm steps) × heights 25–200 (25 mm steps) without 50×25, see [Paper sizes](#paper-sizes) / 40×30，再加宽 50–100（每 10mm）× 高 25–200（每 25mm），不含 50×25，见[纸张尺寸](#纸张尺寸) | 40–100 mm, every 5 mm / 每 5mm（50 = 2″, 75 = 3″, 100 = 4″） |
| CC3, M35 | 40×30, 50×100 (2″×4″), 75×50 (3″×2″), 75×75 (3″×3″), 75×100 (3″×4″) | 40–80 mm, every 5 mm / 每 5mm（50 = 2″, 75 = 3″） |
| CC2 | 40×30, 50×40, 50×50, 50×100 (2″×4″) | 30–55 mm every 5 mm / 每 5mm, + 58 mm（50 = 2″） |

50×25, 50×30 and 50×80 mm are not built in; add them, or any other size, in System Settings →
[Thermal Paper](#thermal-paper-settings). Those settings apply to the queues of every model; a size wider
than a printer's paper is left out of that printer's queues.
50×25、50×30、50×80mm 不再内置，需要时和其他尺寸一样在 系统设置 → [热敏纸设置](#热敏纸设置) 里添加。
这些设置应用到所有型号的队列；超过某台打印机纸宽的尺寸不会加到它的队列里。

Paper wider than the print head is assumed to be centred on it: the PPD declares equal unprintable side
margins and the filter crops both sides (e.g. 80 mm paper on a 72 mm head loses 4 mm per side). Narrower
paper is left-aligned, as on the CC4; use "Horizontal Position / Offset" if your printer differs.
纸宽大于打印头时，假定纸张居中于打印头：PPD 声明左右对称的不可打印边距，过滤器两侧对称裁剪
（例如 80mm 纸配 72mm 打印头，每侧 4mm）。窄于打印头的纸按 CC4 的方式靠左；如果你的打印机不同，可用“横向位置/偏移”调整。

Install one model at a time (run again for each printer) / 每次安装一个型号（每台打印机各运行一次）：
```bash
git clone -b untested https://github.com/DynastyKids/zicox-cpcl-macintosh.git
cd zicox-cpcl-macintosh
make                               # builds the filter, tools and all five PPDs / 构建过滤器、工具和全部 5 个 PPD
./install.sh --model CC3           # CC4 (default), CC2, CC3, M35, HDT334
./install.sh --model CC2 --bt-name "MyPrinter"   # if the Bluetooth name does not start with the model / 蓝牙名称不以型号开头时
```

| Model / 型号 | Queues / 队列 | Bluetooth agent / 蓝牙中继 | Ports (print/control) / 端口（打印/控制） | `zicoxctl` |
|---|---|---|---|---|
| CC4 | `Zicox_CC4_USB`, `Zicox_CC4_BT` | `com.zicox.btrelay` | 9101 / 9102 | `zicoxctl status` |
| CC2 | `Zicox_CC2_USB`, `Zicox_CC2_BT` | `com.zicox.btrelay.CC2` | 9111 / 9112 | `zicoxctl -m CC2 status` |
| CC3 | `Zicox_CC3_USB`, `Zicox_CC3_BT` | `com.zicox.btrelay.CC3` | 9121 / 9122 | `zicoxctl -m CC3 status` |
| M35 | `Zicox_M35_USB`, `Zicox_M35_BT` | `com.zicox.btrelay.M35` | 9131 / 9132 | `zicoxctl -m M35 status` |
| HDT334 | `Zicox_HDT334_USB`, `Zicox_HDT334_BT` | `com.zicox.btrelay.HDT334` | 9141 / 9142 | `zicoxctl -m HDT334 status` |

The USB queue is created when CUPS lists the printer as `usb://<maker>/<MODEL>`; the Bluetooth agent
connects to the first paired device whose name starts with the model name (or `--bt-name`).
`./uninstall.sh` removes all models.
当 CUPS 识别到 `usb://<厂商>/<型号>` 时创建 USB 队列；蓝牙中继连接名称以型号开头（或 `--bt-name` 指定）的第一台已配对设备。
`./uninstall.sh` 会移除全部型号。

The sections below describe the CC4; other models work the same way with their own queue names and sizes.
以下章节以 CC4 为例；其他型号的用法相同，只是队列名称和纸张尺寸不同。

---

## English

A CUPS printer driver for **Zicox CPCL** thermal printers on macOS — the 4″ **CC4** (tested) and, on this
branch, the CC2 (2″), CC3 / M35 (3″) and HDT334 (4″) (untested) — with **USB**, **Bluetooth** and **Wi-Fi**
support. The protocol was implemented from the vendor's Android SDK and verified on a real CC4.

> Unofficial project, not affiliated with Zicox.

### Components

| File | Purpose |
|---|---|
| `src/rastertozicox.c` | CUPS filter: converts raster pages into CPCL `CG` bitmaps, optionally wrapped in the vendor's GZIP frame |
| `tools/gen_ppd.py` | Generates the printer descriptions `ppd/Zicox_<MODEL>.ppd` for every model (paper sizes, media tracking, darkness, speed …, with a Simplified Chinese UI) when you run `make` |
| `src/zicox-btrelay.m` | Bluetooth relay (`ZicoxBluetooth.app`): `127.0.0.1:9101/9102` ⇄ IOBluetooth RFCOMM (SPP) |
| `src/zicoxctl.c` | Command-line tool: status, serial number, self-test, feed, raw send, text with built-in printer fonts, paper settings |
| `src/prefpane/` | "Thermal Paper" pane in System Settings (`ZicoxPaper.prefPane`): paper type, default size, your own sizes |
| `src/zcpaper.h` | Reads and changes the paper settings in the queues' PPDs; shared by the pane, `zicoxctl paper` and the installer |
| `tools/cpcl_preview.py` | Renders a CPCL job to PNG so output can be checked without printing |
| `packaging/` | Builds the `.pkg` installer (part of `make`): install scripts, LaunchAgent, installer pages |

### Requirements

**To build (`make`)**

| Dependency | Provides | How to get it |
|---|---|---|
| macOS 11 or later, Apple silicon or Intel | | |
| Xcode Command Line Tools (or full Xcode) | `cc` (clang), `make`, `python3`, and the macOS SDK: CUPS, zlib, iconv, Foundation, IOBluetooth | `xcode-select --install` |
| Tools built into macOS | `codesign`, `pkgbuild`, `productbuild`, `pkgutil`, `mkbom`, `lsbom`, `plutil`, `PlistBuddy`, `ditto`, `cpio`, `gzip`, `xattr` | nothing to install |

Nothing else is needed: no Homebrew, no pip packages, no third-party libraries (the Python scripts use
only the standard library). The driver is built for both Apple silicon and Intel, so one build works on
any Mac. To check that the Command Line Tools are installed, run `xcode-select -p`; it prints a folder
such as `/Library/Developer/CommandLineTools`. (`/usr/bin/python3` exists on every Mac, but without the
Command Line Tools it only offers to install them.)

Optional: an Apple *Developer ID Installer* certificate, only for signing the package
(see [Installer package](#installer-package-pkg)).

**To install and print**

* macOS 11 or later, Apple silicon or Intel. A Mac that installs the `.pkg` needs nothing else: the
  printing system (CUPS) is part of macOS. `./install.sh` needs the build output above.
* An administrator password (the driver is installed in `/Library`).
* A Zicox CC4 printer, connected by USB cable, paired over Bluetooth (the Mac needs Bluetooth), or on
  the same network for Wi-Fi.

### Build

In Terminal, in the project's root folder:

```bash
git clone -b untested https://github.com/DynastyKids/zicox-cpcl-macintosh.git
cd zicox-cpcl-macintosh
make
```

`make` compiles the driver and also packs it into an installer package, `build/ZicoxCC4-1.0.pkg`.
Then install it in either of two ways:

* **Installer package**: double-click `build/ZicoxCC4-1.0.pkg` (Finder: `open build`), or copy it to
  any other Mac and double-click it there; that Mac does not need Xcode tools. See
  [Installer package](#installer-package-pkg).
* **Install script**: `./install.sh` (asks for the administrator password); it can also add a Wi-Fi queue.

`make driver` builds only the driver without the package; `make clean` deletes all build output.

### Install script

```bash
./install.sh                 # asks for the administrator password
```

Options: `./install.sh --wifi <IP>` also adds a Wi-Fi queue; `--no-usb` / `--no-bt` skip those queues.
Uninstall with `./uninstall.sh`.

Installed files: filter in `/Library/Printers/Zicox/Filter/`, PPD at
`/Library/Printers/PPDs/Contents/Resources/Zicox_CC4.ppd`, `zicoxctl` in `/usr/local/bin/`, and the
Bluetooth relay `/Library/Printers/Zicox/ZicoxBluetooth.app`, which runs as the user LaunchAgent
`com.zicox.btrelay` (log: `/tmp/zicox-btrelay.log`), and the Thermal Paper pane in
`/Library/PreferencePanes/ZicoxPaper.prefPane`.

Queues created (running the script again keeps existing queues' defaults and your own paper sizes):

* `Zicox_CC4_USB` — USB (`usb://Zicox/CC4?serial=…`, detected automatically)
* `Zicox_CC4_BT` — Bluetooth (`socket://127.0.0.1:9101`, through the relay)
* `Zicox_CC4_WiFi` — only with `--wifi <IP>` (raw TCP port 9100)

### Installer package (.pkg)

`make` builds `build/ZicoxCC4-1.0.pkg` (rebuilt only when something has changed; `make pkg` always
rebuilds it). Double-click it, or copy it to another Mac first. It installs the same files and creates
the USB queue (if the printer is connected and switched on) and the Bluetooth queue, as `./install.sh`
does. Differences:

* `zicoxctl` is installed in `/Library/Printers/Zicox/bin/`, with a link in `/usr/local/bin/`.
* It cannot ask for an IP address, so it adds no Wi-Fi queue. Add one afterwards:
  `sudo lpadmin -p Zicox_CC4_WiFi -E -v socket://<IP>:9100 -P /Library/Printers/PPDs/Contents/Resources/Zicox_CC4.ppd -o zcCompress=On`
* Installing over an earlier version keeps existing queues, their defaults and your own paper sizes;
  only their PPD is updated.
* The Thermal Paper pane goes to `/Library/PreferencePanes/`.
* It installs the PPDs of all models but creates queues for the CC4 only; for another model, run
  `./install.sh --model MODEL` from a clone (it sets up that model's Bluetooth agent). Queues of other
  models made earlier get their new PPD.
* Uninstall with `sudo /Library/Printers/Zicox/uninstall.sh`.

The package is **not signed** by default, so on another Mac Gatekeeper blocks it the first time
("cannot verify the developer"). Open System Settings → Privacy & Security and click **Open Anyway**, or
install from Terminal: `sudo installer -pkg ZicoxCC4-1.0.pkg -target /`. With an Apple Developer ID
Installer certificate you can sign it: `make pkg SIGN_ID="Developer ID Installer: Name (TEAMID)"`
(and notarize it with `xcrun notarytool` so it opens without warnings). The version number comes from
`CFBundleShortVersionString` in `src/Info.plist`.

### Bluetooth

1. Pair the CC4 in System Settings → Bluetooth.
2. On current macOS, opening the `/dev/cu.CC4_xxxx` serial port created by pairing does **not** bring up
   the Bluetooth link, so the driver opens an RFCOMM channel through IOBluetooth instead. Bluetooth is
   privacy-protected: the first time, macOS asks whether "Zicox CC4 蓝牙打印" may use Bluetooth. Click
   **Allow** (you can change it later in System Settings → Privacy & Security → Bluetooth).
3. Test the link (printer switched on):
   ```bash
   zicoxctl status        # OK / PAPER OUT / COVER OPEN (via 127.0.0.1:9102)
   zicoxctl sn            # serial number
   zicoxctl selftest      # print the self-test page
   ```
4. Print to `Zicox CC4 (Bluetooth)`. Each job opens a Bluetooth connection (about 2–3 s) and closes it
   afterwards, so a phone can still use the printer between jobs.
5. The printer status is checked before each job. If paper is out or the cover is open, the job is refused
   and CUPS retries it. The same happens when the printer is off, out of range or connected to another
   device, so no job is lost.
6. The relay runs in the logged-in user's session; Bluetooth jobs wait until the next login after logging out.

The Bluetooth and Wi-Fi queues use **compressed transfer (GZIP)** by default (the vendor's frame format,
tested over Bluetooth): a 70×50 mm label shrinks from 24 KB to 4.4 KB. The USB queue does not compress
by default; to turn it on: `sudo lpadmin -p Zicox_CC4_USB -o zcCompress=On`

All queues default to **continuous paper**. When you load die-cut labels, switch to labels in
[Thermal Paper settings](#thermal-paper-settings), or set "Media Tracking" to "Label Gap" in the print dialog.

### Thermal Paper settings

**System Settings → Thermal Paper** (at the bottom of the sidebar) keeps the paper settings, so they need
not be chosen in the print dialog each time:

* **Paper loaded in the printer**: continuous paper (roll), labels with gaps, or black mark paper
  (mark on the left or right).
* **Default paper size**: used when the print dialog or `lp` does not choose one.
* **My sizes**: add sizes, width × height in mm (20–104 mm wide, 10–1000 mm high), or a continuous roll
  of any width. They are listed first in the print dialog, e.g. "40 x 28 mm (Custom)". For labels,
  enter the size of one label without the gap: for 40×30 mm labels with a 2 mm gap, 40 × 28. A size that
  already exists is refused, because CUPS treats two sizes with the same dimensions as one.

The pane follows the macOS language (System Settings → General → Language & Region): English, 简体中文,
繁體中文, 日本語, 한국어, Deutsch, Français and Español; with any other language it is in English. After
changing the language, quit and reopen System Settings. Translations live in
`src/prefpane/<language>.lproj/Localizable.strings` (keys are the English texts).

Changes take effect at once and apply to every Zicox queue (USB, Bluetooth, Wi-Fi). They are stored in
each queue's PPD (`lpadmin -P`, which admin users may run without a password), so every app and `lp`
uses them. An app that was open may need to be reopened to see new sizes. Installing a new driver
version keeps them. The same settings from the command line:

```bash
zicoxctl paper                     # show paper type, default size and sizes (* = your sizes)
zicoxctl paper media gap           # cont | gap | mark-left | mark-right
zicoxctl paper add 40x28           # a fixed-length size; "add roll40" adds a 40 mm roll
zicoxctl paper default 40x28       # default size (also e.g. Roll100mm, 60x50mm)
zicoxctl paper remove 40x28
zicoxctl paper -q Zicox_CC4_USB media cont   # one queue only
```

### Print options (Print dialog → Printer Features)

| Option | Description |
|---|---|
| Media Size | See [Paper sizes](#paper-sizes); custom sizes 20–104 mm wide are also available |
| Media Tracking | Continuous (default) / Label Gap / Black Mark Left / Black Mark Right → `GAP-SENSE` / `BAR-SENSE` + `FORM`. **Do not choose Label Gap or Black Mark with continuous paper**: the printer keeps feeding while it looks for a gap or mark |
| Darkness | `CONTRAST 0–3` (default: printer setting) |
| Print Speed | `SPEED 0–5` |
| Dithering | Threshold (sharpest text and barcodes, default) / Error Diffusion (photos) / Ordered |
| Black Level | Lighter or darker overall |
| Horizontal Position / Offset | Left-aligned or centred on the 104 mm head, plus 0–20 mm fine offset |
| Feed After Print | Default **3 mm** (`POSTFEED 24`) so the print clears the tear/cut edge; 0–30 mm. Continuous paper only: with Label Gap or Black Mark, `FORM` already stops at the next label, and an extra feed would eject a blank label |
| Rotate 180 Degrees, Trim Blank Tail, Compressed Transfer | |

#### Paper sizes

Paper sits against the left side of the paper bay. The driver left-aligns from dot 0 of the print head,
so no offset is needed. All paper is treated as continuous by default.

Fixed-length sizes (width × height, at the top of the list), named `<width>x<height>mm`, e.g. `60x25mm`,
`80x125mm`, `100x150mm`:

| | Values |
|---|---|
| Width | 50, 60, 70, 80, 90, 100 mm (10 mm steps) |
| Height | 25, 50, 75, 100, 125, 150, 175, 200 mm (25 mm steps) |

That is 47 sizes (50 × 25 mm is left out; add it under [My sizes](#thermal-paper-settings) if you need it), plus `40x30mm` (40 × 30 mm), listed first. Sizes that match whole inches also show them, e.g. `50x100mm` (2″×4″), `100x150mm` (4″×6″).

Continuous rolls, by width only, 40–100 mm in 5 mm steps: `Roll40mm`, `Roll45mm`, `Roll50mm` (2″), `Roll55mm` …
`Roll75mm` (3″) … `Roll100mm` (4″). **The default is `Roll100mm`.** The page is 300 mm long; the blank
top and bottom are trimmed, so the printout is only as long as its content (plus the 3 mm feed).
Fixed-length sizes always print at their full length.

Examples:
```bash
lp -d Zicox_CC4_BT -o PageSize=Roll50mm -o zcDarkness=Dark label.pdf
lpoptions -p Zicox_CC4_USB -l      # list all options
```

### Built-in printer fonts

When printing through CUPS, the whole page is rendered on the Mac as a bitmap, so any Mac font works and
the printer's fonts are not used. The built-in fonts (listed under FONTS on the self-test page, e.g.
Source Han Sans / 思源黑体, Source Han Serif / 思源宋体, SysFont) can be used directly with `zicoxctl text`,
which is faster:

```bash
zicoxctl text "Line 1\nLine 2"                    # font 24 (GBK 24×24 bitmap font)
zicoxctl text -f 思源黑体 -s 32 "思源黑体 32"       # as in the vendor sample: T 思源黑体 32 x y text
zicoxctl text -m gap -f 55 "small text"           # label paper (default -m cont, continuous)
echo "several lines" | zicoxctl text -
```
Text is sent as GBK by default (as in the vendor sample); use `-e UTF-8` for UTF-8.
The 00/09/10/80… numbers on the self-test page are font slots; how they map to the font argument of the
`T` command has not been verified.

### Other commands

```bash
zicoxctl feed            # feed to the next label (label paper only! continuous paper keeps feeding)
zicoxctl feed mark       # black-mark paper
zicoxctl send job.cpcl   # send a raw CPCL / ESC-POS file
zicoxctl -n 192.168.1.50 status    # Wi-Fi printer (without -n: the Bluetooth relay, 127.0.0.1:9102)
```
Send raw data over USB through CUPS: `lp -d Zicox_CC4_USB -o raw job.cpcl`.

### Debugging

```bash
# Inspect driver output without printing
cupsfilter -p ppd/Zicox_CC4.ppd -m application/vnd.cups-raster -o PageSize=100x50mm label.pdf > /tmp/l.ras
build/rastertozicox 1 me t 1 "" /tmp/l.ras > /tmp/l.cpcl
python3 tools/cpcl_preview.py /tmp/l.cpcl      # writes /tmp/l-p1.png …

tail -f /tmp/zicox-btrelay.log                 # Bluetooth relay log
cupsctl --debug-logging; tail -f /var/log/cups/error_log
```

### Protocol notes (from the vendor SDK)

* Page header `! 0 200 200 <height dots> <copies>`, `PAGE-WIDTH <dots>`; 8 dots/mm, 832-dot (104 mm) head.
* Bitmap `CG <bytes per row> <rows> <x> <y> <binary>`, 1 = black, MSB first.
* Compressed frame: standard gzip with bytes 4–7 replaced by the frame length and the last 4 bytes by the
  CRC32 of bytes `[8, len-4)`.
* Status `1D 99 00 00` → `1D 99 <s> FF` (bit 0 paper out, bit 1 cover open); serial number `1D 49 44 00`;
  self-test `1F 52 …ui_prn_selftest`.
* USB VID 0x0483 / PID 0x5743 (USB printer class), Bluetooth SPP, Wi-Fi TCP 9100.

---

## 中文

适用于 **Zicox CPCL** 热敏打印机的 macOS CUPS 驱动：4″ 的 **CC4**（已测试），以及本分支新增的 CC2（2″）、
CC3 / M35（3″）、HDT334（4″）（未测试），支持 **USB / 蓝牙 / Wi-Fi**。协议依据厂商 Android SDK 实现，并已在 CC4 真机上验证。

> 非官方项目，与 Zicox 无关联。

### 组成

| 文件 | 作用 |
|---|---|
| `src/rastertozicox.c` | CUPS 过滤器：把系统光栅页转为 CPCL `CG` 位图（可选厂商 GZIP 压缩帧） |
| `tools/gen_ppd.py` | 运行 `make` 时为每个型号生成打印机描述 `ppd/Zicox_<型号>.ppd`（纸张尺寸、定位方式、浓度、速度等选项，含中文界面） |
| `src/zicox-btrelay.m` | 蓝牙中继（`ZicoxBluetooth.app`）：`127.0.0.1:9101/9102` ⇄ IOBluetooth RFCOMM（SPP） |
| `src/zicoxctl.c` | 命令行工具：查状态、序列号、自检、走纸、发送原始指令、用打印机内置字库打字、纸张设置 |
| `src/prefpane/` | 系统设置里的“热敏纸设置”面板（`ZicoxPaper.prefPane`）：纸张类型、默认尺寸、自定义尺寸 |
| `src/zcpaper.h` | 读取和修改各队列 PPD 中的纸张设置，面板、`zicoxctl paper` 和安装程序共用 |
| `tools/cpcl_preview.py` | 把 CPCL 作业渲染成 PNG，不耗纸即可检查输出 |
| `packaging/` | 生成 `.pkg` 安装包（`make` 时一并生成）：安装脚本、LaunchAgent、安装器页面 |

### 系统要求与依赖

**编译（`make`）需要**

| 依赖 | 提供 | 获取方式 |
|---|---|---|
| macOS 11 或更新版本，Apple 芯片或 Intel | | |
| Xcode 命令行工具（或完整的 Xcode） | `cc`（clang）、`make`、`python3`，以及 macOS SDK：CUPS、zlib、iconv、Foundation、IOBluetooth | `xcode-select --install` |
| macOS 自带的工具 | `codesign`、`pkgbuild`、`productbuild`、`pkgutil`、`mkbom`、`lsbom`、`plutil`、`PlistBuddy`、`ditto`、`cpio`、`gzip`、`xattr` | 无需安装 |

除此之外不需要任何东西：不需要 Homebrew、pip 包或第三方库（Python 脚本只用标准库）。
驱动同时编译 Apple 芯片和 Intel 两种架构，一次编译可用于任何 Mac。
检查命令行工具是否已安装：运行 `xcode-select -p`，会显示类似 `/Library/Developer/CommandLineTools` 的路径。
（每台 Mac 都有 `/usr/bin/python3`，但没装命令行工具时它只会提示安装。）

可选：Apple *Developer ID Installer* 证书，仅用于给安装包签名（见[安装包](#安装包pkg)）。

**安装和打印需要**

* macOS 11 或更新版本，Apple 芯片或 Intel。用 `.pkg` 安装的 Mac 不需要其他东西，打印系统（CUPS）是 macOS 自带的。
  `./install.sh` 则需要先按上面的要求编译。
* 管理员密码（驱动安装在 `/Library` 下）。
* Zicox CC4 打印机：用 USB 线连接、通过蓝牙配对（Mac 需有蓝牙），或用 Wi-Fi 时与 Mac 在同一网络。

### 编译

在终端中进入项目根目录执行：

```bash
git clone -b untested https://github.com/DynastyKids/zicox-cpcl-macintosh.git
cd zicox-cpcl-macintosh
make
```

`make` 会编译驱动，并同时打包成安装包 `build/ZicoxCC4-1.0.pkg`。之后任选一种方式安装：

* **安装包**：双击 `build/ZicoxCC4-1.0.pkg`（可用 `open build` 在访达中打开），也可以拷到其他 Mac 上双击安装，
  那台 Mac 不需要装 Xcode 工具。详见[安装包](#安装包pkg)。
* **安装脚本**：`./install.sh`（会请求管理员密码），还可以同时添加 Wi-Fi 队列。

只编译驱动、不打包：`make driver`；删除所有编译结果：`make clean`。

### 安装脚本

```bash
./install.sh                 # 会请求管理员密码
```

可选参数：`./install.sh --wifi <IP>` 额外创建 Wi-Fi 队列；`--no-usb` / `--no-bt` 跳过对应队列。
卸载：`./uninstall.sh`

安装位置：过滤器 `/Library/Printers/Zicox/Filter/`，PPD `/Library/Printers/PPDs/Contents/Resources/Zicox_CC4.ppd`，
`zicoxctl` 在 `/usr/local/bin/`，蓝牙中继 `/Library/Printers/Zicox/ZicoxBluetooth.app`，
以用户级 LaunchAgent `com.zicox.btrelay` 运行（日志 `/tmp/zicox-btrelay.log`），
“热敏纸设置”面板 `/Library/PreferencePanes/ZicoxPaper.prefPane`。

会创建的队列（再次运行脚本时，已有队列的默认设置和自定义尺寸会保留）：

* `Zicox_CC4_USB` — USB（自动识别 `usb://Zicox/CC4?serial=…`）
* `Zicox_CC4_BT` — 蓝牙（`socket://127.0.0.1:9101`，经中继转发）
* `Zicox_CC4_WiFi` — 仅在 `--wifi <IP>` 时创建（裸 TCP 9100）

### 安装包（.pkg）

`make` 会生成 `build/ZicoxCC4-1.0.pkg`（只在有改动时重新打包；`make pkg` 则总是重新打包）。
直接双击安装，或先拷到其他 Mac 上再双击。安装的文件和 `./install.sh` 相同，并会创建 USB 队列
（打印机已连接并开机时）和蓝牙队列。不同之处：

* `zicoxctl` 装在 `/Library/Printers/Zicox/bin/`，并在 `/usr/local/bin/` 建立链接。
* 安装包无法询问 IP 地址，因此不会创建 Wi-Fi 队列，请安装后自行添加：
  `sudo lpadmin -p Zicox_CC4_WiFi -E -v socket://<IP>:9100 -P /Library/Printers/PPDs/Contents/Resources/Zicox_CC4.ppd -o zcCompress=On`
* 覆盖安装旧版本时会保留已有队列、默认设置和自定义尺寸，只更新 PPD。
* “热敏纸设置”面板安装在 `/Library/PreferencePanes/`。
* 安装包会安装所有型号的 PPD，但只创建 CC4 的队列；其他型号请在克隆的仓库中运行
  `./install.sh --model 型号`（同时配置该型号的蓝牙中继）。之前已创建的其他型号队列会更新为新的 PPD。
* 卸载：`sudo /Library/Printers/Zicox/uninstall.sh`

安装包默认**未签名**，在其他 Mac 上首次打开会被“门禁”（Gatekeeper）拦截（“无法验证开发者”）。
请到“系统设置 → 隐私与安全性”点击**仍要打开**，或在终端安装：`sudo installer -pkg ZicoxCC4-1.0.pkg -target /`。
如有 Apple Developer ID Installer 证书，可以签名：`make pkg SIGN_ID="Developer ID Installer: Name (TEAMID)"`
（再用 `xcrun notarytool` 公证，打开时就不会有警告）。版本号取自 `src/Info.plist` 的 `CFBundleShortVersionString`。

### 蓝牙

1. 系统设置 → 蓝牙，配对 CC4。
2. 在当前的 macOS 上，打开配对后生成的 `/dev/cu.CC4_xxxx` 串口**不会**建立蓝牙连接，
   所以驱动通过 IOBluetooth 直接打开 RFCOMM 通道。蓝牙属于隐私权限，首次运行时 macOS 会询问
   “Zicox CC4 蓝牙打印”是否可以使用蓝牙，请点**允许**（之后可在 系统设置 → 隐私与安全性 → 蓝牙 中修改）。
3. 测试链路（打印机需开机）：
   ```bash
   zicoxctl status        # OK / PAPER OUT / COVER OPEN（经 127.0.0.1:9102）
   zicoxctl sn            # 序列号
   zicoxctl selftest      # 打印自检页
   ```
4. 选择 `Zicox CC4 (Bluetooth)` 打印即可。每个作业建立一次蓝牙连接（约 2–3 秒）、发完断开，
   手机等设备在两次作业之间仍可连接。
5. 作业前会查询状态：缺纸/开盖时拒绝作业，CUPS 会自动重试。
   打印机关机、超出范围或正被其他设备连接时同样会重试，作业不会丢失。
6. 中继运行在登录用户的会话中，注销后蓝牙作业会等到下次登录再打印。

蓝牙和 Wi-Fi 队列默认开启 **压缩传输(GZIP)**（厂商 SDK 的压缩帧格式，已经蓝牙实测）：
70×50mm 样张从 24 KB 降到 4.4 KB。USB 队列默认不压缩，需要时可开启：
`sudo lpadmin -p Zicox_CC4_USB -o zcCompress=On`

所有队列默认按 **连续纸** 打印。换成标签纸时，在[热敏纸设置](#热敏纸设置)里改为标签纸，
或在打印对话框里把“纸张定位”改为“标签间隙”。

### 热敏纸设置

**系统设置 → 热敏纸设置**（侧边栏最下方）用来保存纸张设置，不用每次在打印对话框里重新选：

* **打印机里装的纸**：连续纸（卷纸）、标签纸（有间隙）、黑标纸（黑标在左侧或右侧）。
* **默认纸张尺寸**：打印对话框或 `lp` 没有指定尺寸时使用。
* **我的尺寸**：按 宽 × 高（mm）添加尺寸（宽 20–104mm，高 10–1000mm），或任意宽度的连续纸。
  添加的尺寸排在打印对话框纸张列表的最前面，如“40 x 28 mm (Custom)”。标签纸请填一张标签（不含间隙）
  的大小：40×30mm、间隙 2mm 的标签纸填 40 × 28。已有的尺寸不能重复添加，因为 CUPS 会把大小相同的
  两个尺寸当成同一个。

面板跟随 macOS 的语言设置（系统设置 → 通用 → 语言与地区）：English、简体中文、繁體中文、日本語、
한국어、Deutsch、Français、Español；其他语言显示英文。更改语言后，请退出并重新打开系统设置。
翻译文件在 `src/prefpane/<语言>.lproj/Localizable.strings`（键为英文原文）。

修改立即生效，并应用到所有 Zicox 队列（USB、蓝牙、Wi-Fi）。设置保存在各队列的 PPD 里
（通过 `lpadmin -P`，管理员账户无需输入密码），所有应用和 `lp` 都会使用。已经打开的应用可能需要
重新打开才能看到新尺寸。安装新版驱动时会保留这些设置。命令行里也可以做同样的设置：

```bash
zicoxctl paper                     # 查看纸张类型、默认尺寸和全部尺寸（* 为自定义尺寸）
zicoxctl paper media gap           # cont | gap | mark-left | mark-right
zicoxctl paper add 40x28           # 定长尺寸；“add roll40”添加 40mm 连续纸
zicoxctl paper default 40x28       # 默认尺寸（也可以是 Roll100mm、60x50mm 等）
zicoxctl paper remove 40x28
zicoxctl paper -q Zicox_CC4_USB media cont   # 只改一个队列
```

### 打印选项（打印对话框 → 打印机功能）

| 选项 | 说明 |
|---|---|
| 纸张尺寸 | 见下方[纸张尺寸](#纸张尺寸)，另有自定义尺寸（宽 20–104mm） |
| 纸张定位 | 连续纸（默认）/ 标签间隙 / 左黑标 / 右黑标 → `GAP-SENSE` / `BAR-SENSE` + `FORM`。**装连续纸时不要选“标签间隙”或黑标**：打印机找不到间隙或黑标，会一直出纸 |
| 打印浓度 | `CONTRAST 0–3`（默认用打印机设置） |
| 打印速度 | `SPEED 0–5` |
| 图像处理 | 阈值（文字和条码最清晰，默认）/ 误差扩散（照片）/ 有序抖动 |
| 黑白阈值 | 整体偏淡或偏黑 |
| 横向位置 / 偏移 | 窄纸靠左或居中于 104mm 打印头，另可微调 0–20mm |
| 打印后走纸 | 默认 **3 mm**（`POSTFEED 24`），让打印内容越过切纸刀口；可选 0–30 mm。仅对连续纸生效：标签间隙/黑标模式下 `FORM` 已经停在下一张标签，再多走纸会吐出一张空白标签 |
| 旋转180度、连续纸裁掉尾部空白、压缩传输 | |

#### 纸张尺寸

纸张靠纸仓最左侧放置，驱动从打印头第 0 点开始左对齐，不需要偏移。默认所有纸都按连续纸打印。

定长尺寸（宽 × 高，列表开头），名称为 `<宽>x<高>mm`，如 `60x25mm`、`80x125mm`、`100x150mm`：

| | 取值 |
|---|---|
| 宽 | 50、60、70、80、90、100 mm（每 10mm 一档） |
| 高 | 25、50、75、100、125、150、175、200 mm（每 25mm 一档） |

共 47 种（不含 50 × 25 mm，需要时在[我的尺寸](#热敏纸设置)里添加），另加 `40x30mm`（40 × 30 mm，排在最前）。正好是整英寸的尺寸会同时标出英寸，如 `50x100mm` (2″×4″)、`100x150mm` (4″×6″)。

连续纸（只按宽度区分，40–100mm 每 5mm 一档）：`Roll40mm`、`Roll45mm`、`Roll50mm` (2″)、`Roll55mm` … `Roll75mm` (3″) …
`Roll100mm` (4″)，**默认 `Roll100mm`**。页面长 300mm，打印时自动裁掉顶部和底部空白，
内容多长就出多长的纸（再加默认 3mm 走纸）；定长尺寸则按固定长度出纸。

命令行示例：
```bash
lp -d Zicox_CC4_BT -o PageSize=Roll50mm -o zcDarkness=Dark label.pdf
lpoptions -p Zicox_CC4_USB -l      # 查看全部选项
```

### 内置字库

经 CUPS 打印时，整页都由 Mac 渲染成位图，因此能使用 Mac 上的任何字体，不依赖打印机字库。
打印机内置字库（自检页 FONTS 部分：思源黑体、思源宋体、SysFont 等）可以通过 `zicoxctl text` 直接使用，速度更快：

```bash
zicoxctl text "第一行\n第二行"                     # 字体 24（GBK 24×24 点阵）
zicoxctl text -f 思源黑体 -s 32 "思源黑体 32 点"    # 厂商示例用法：T 思源黑体 32 x y 文本
zicoxctl text -m gap -f 55 "小号字"                # 标签纸（默认 -m cont 连续纸）
echo "多行文本" | zicoxctl text -
```
文本默认按 GBK 编码发送（与厂商示例一致），可用 `-e UTF-8` 改为 UTF-8。
自检页中的 00/09/10/80… 是字库槽号；它们与 `T` 指令中字体参数的对应关系尚未经过验证。

### 其他命令

```bash
zicoxctl feed            # 走到下一张标签（仅标签纸！连续纸会一直出纸）
zicoxctl feed mark       # 黑标纸
zicoxctl send job.cpcl   # 发送原始 CPCL/ESC-POS 文件
zicoxctl -n 192.168.1.50 status    # Wi-Fi 打印机（不加 -n 时默认经蓝牙中继 127.0.0.1:9102）
```
USB 原始数据请经 CUPS 发送：`lp -d Zicox_CC4_USB -o raw job.cpcl`。

### 调试

```bash
# 不打印，只看驱动输出
cupsfilter -p ppd/Zicox_CC4.ppd -m application/vnd.cups-raster -o PageSize=100x50mm label.pdf > /tmp/l.ras
build/rastertozicox 1 me t 1 "" /tmp/l.ras > /tmp/l.cpcl
python3 tools/cpcl_preview.py /tmp/l.cpcl      # 生成 /tmp/l-p1.png …

tail -f /tmp/zicox-btrelay.log                 # 蓝牙中继日志
cupsctl --debug-logging; tail -f /var/log/cups/error_log
```

### 协议要点（来自厂商 SDK）

* 页头 `! 0 200 200 <高度点数> <份数>`，`PAGE-WIDTH <点数>`；8 点/mm，打印头 832 点（104mm）。
* 位图 `CG <每行字节数> <行数> <x> <y> <二进制>`，1=黑，高位在左。
* 压缩帧：标准 gzip，第 4–7 字节改为帧总长，最后 4 字节改为 `[8, len-4)` 区间的 CRC32。
* 状态 `1D 99 00 00` → `1D 99 <s> FF`（bit0 缺纸，bit1 开盖）；序列号 `1D 49 44 00`；自检 `1F 52 …ui_prn_selftest`。
* USB VID 0x0483 / PID 0x5743（USB 打印机类），蓝牙 SPP，Wi-Fi TCP 9100。
