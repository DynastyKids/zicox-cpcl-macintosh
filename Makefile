CC      ?= cc
CFLAGS  ?= -O2 -Wall -Wextra -Wno-deprecated-declarations -Wno-unused-parameter
ARCHS   ?= -arch arm64 -arch x86_64
MINOS   ?= -mmacosx-version-min=11.0

MODELS = CC4 CC2 CC3 M35 HDT334
PPDS = $(MODELS:%=ppd/Zicox_%.ppd)
APP = build/ZicoxBluetooth.app
PANE = build/ZicoxPaper.prefPane
BIN = build/rastertozicox $(APP)/Contents/MacOS/zicox-btrelay build/zicoxctl $(PANE)/Contents/MacOS/ZicoxPaper
VERSION := $(shell /usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' src/Info.plist)
PKG = build/ZicoxCC4-$(VERSION).pkg
PKG_SRC = packaging/build_pkg.sh packaging/Distribution.xml packaging/com.zicox.btrelay.plist \
          $(wildcard packaging/scripts/* packaging/resources/*) uninstall.sh

# `make` builds the driver and the installer package; `make driver` builds only the driver.
all: driver $(PKG)

driver: $(BIN) $(PPDS)

build:
	mkdir -p build

build/rastertozicox: src/rastertozicox.c | build
	$(CC) $(CFLAGS) $(ARCHS) $(MINOS) -o $@ $< -lcups -lz

$(APP)/Contents/MacOS/zicox-btrelay: src/zicox-btrelay.m src/zcio.h src/Info.plist | build
	mkdir -p $(APP)/Contents/MacOS
	cp src/Info.plist $(APP)/Contents/Info.plist
	$(CC) $(CFLAGS) -fobjc-arc $(ARCHS) $(MINOS) -o $@ $< -framework Foundation -framework IOBluetooth \
	    -sectcreate __TEXT __info_plist src/Info.plist
	codesign -s - -f -i com.zicox.btrelay $(APP)

build/zicoxctl: src/zicoxctl.c src/zcio.h src/zcpaper.h | build
	$(CC) $(CFLAGS) $(ARCHS) $(MINOS) -o $@ $< -liconv

# "Thermal Paper" pane for System Settings (installed in /Library/PreferencePanes).
PANE_RES = src/prefpane/Info.plist $(wildcard src/prefpane/*.lproj/*.strings) build/ZicoxPaper.icns
$(PANE)/Contents/MacOS/ZicoxPaper: src/prefpane/ZicoxPaperPane.m src/zcpaper.h $(PANE_RES) | build
	rm -rf $(PANE)
	mkdir -p $(PANE)/Contents/MacOS $(PANE)/Contents/Resources
	sed 's/@VERSION@/$(VERSION)/' src/prefpane/Info.plist > $(PANE)/Contents/Info.plist
	cp -R src/prefpane/*.lproj build/ZicoxPaper.icns $(PANE)/Contents/Resources/
	$(CC) $(CFLAGS) -fobjc-arc $(ARCHS) $(MINOS) -bundle -o $@ $< -framework Cocoa -framework PreferencePanes
	codesign -s - -f -i com.zicox.paperpane $(PANE)

# Pane icon, drawn at build time (tools/mkicon.m) so the repository holds no binary files.
build/mkicon: tools/mkicon.m | build
	$(CC) -fobjc-arc -o $@ $< -framework Cocoa

build/ZicoxPaper.icns: build/mkicon
	rm -rf build/ZicoxPaper.iconset
	build/mkicon build/ZicoxPaper.iconset
	iconutil -c icns -o $@ build/ZicoxPaper.iconset

ppd/Zicox_%.ppd: tools/gen_ppd.py
	mkdir -p ppd
	python3 -I tools/gen_ppd.py $* > $@

# Installer package build/ZicoxCC4-<version>.pkg, rebuilt when its inputs change.
$(PKG): $(BIN) $(PPDS) $(PKG_SRC)
	SIGN_ID="$(SIGN_ID)" packaging/build_pkg.sh

# Always rebuild the package (e.g. to sign it: make pkg SIGN_ID="Developer ID Installer: ...").
pkg: driver
	SIGN_ID="$(SIGN_ID)" packaging/build_pkg.sh

clean:
	rm -rf build ppd

.PHONY: all driver pkg clean
