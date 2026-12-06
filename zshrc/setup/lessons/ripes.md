# Ripes (RISC-V simulator) — built from source

Source: `~/.local/src/Ripes` (git, submodule `external/VSRTL`), binary `~/.local/src/Ripes/build/Ripes`,
symlinked as `~/.local/bin/ripes`. Built by the old Fedora setup; the Arch setup does not
install it yet — AUR `ripes-git` does the same thing (below).

## Why

### Why not the release binary
The GitHub release is a **static** Qt build (`file` says `static-pie`). A static Qt cannot load
external plugins, and Kvantum (`libkvantum.so`) and qt6ct are plugins — so it ignored
`QT_STYLE_OVERRIDE=kvantum` and rendered in stock Fusion. No Fedora, COPR or Flathub package
exists (2026-09); AUR has `ripes-git`, which is the same idea as this.

### Theme
Qt style comes from Kvantum like any Qt app. On top of that Ripes has its own light/dark setting
(`~/.config/Ripes/Ripes.conf`, `color_scheme=`: 0 system, 1 light, 2 dark) which `thememode.sh`
writes from the flavor (latte → 1, others → 2). `darkmode=` is the processor-tab toggle, set the
same way. Ripes reads the file at startup and writes it back on exit, so switch flavor with Ripes
closed (or restart it) — one left open across a switch will put the old value back when it quits.

## Recurring operations

### Update
```sh
cd ~/.local/src/Ripes
git pull --recurse-submodules
ninja -C build
```
If upstream changed its CMake files or a build dep, delete `build/` and reconfigure:
`cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DRIPES_BUILD_TESTS=OFF`.
