# MguDisplay - one installer for the MGU 10.25" display on EntryNav2

> **Warning: you use this at your own risk.** MguDisplay changes system files of the head unit. A mistake, another software version or a power loss during installation can leave the unit without a picture or not working at all.
> The author gives no warranty and is not liable for any damage to the unit, the display or the car, or for any other consequences. Do not rely on the rear camera or its guide lines until you have checked them yourself.
> This project is not affiliated with or endorsed by BMW.

Puts together everything that works in the car (F44, EntryNav2 Alpine FR21.0, software 002_170, LG display 9826390, 29 December 2026):

| Part | What it does | Where it comes from |
|---|---|---|
| `panel` | picture output at 1920x720, 89.6 MHz (formerly `panel-t4.ko`) | `PanelEntryEvo/patch_panel.py` |
| `m4auto` + `m4mgu` | at every start teaches the M4 (its RAM only) to keep the display's signal alive | `PanelEntryEvo/boot`, `host` |
| `videoapp` | start animation and rear camera in full size | `PanelEntryEvo/videoapp`, `LayerScale/make.py` |
| `map` | navigation map in full size | `LayerScale/make.py` |

The package contains no BMW files, only the changed bytes (`*.patch`). The installer patches the files that are already on the unit and checks their MD5 sums before and after.

## Installation

On the PC, in the project folder:

```powershell
scp dist\MguDisplay.tar root@169.254.1.0:/tmp/
```

On the unit:

```sh
cd /tmp && rm -rf MguDisplay && tar -xf MguDisplay.tar && cd MguDisplay && sh install.sh
```

Only the start service (`m4auto` + `m4mgu`), without changing any BMW file:

```sh
cd /tmp && rm -rf MguDisplay && tar -xf MguDisplay.tar && cd MguDisplay && sh install.sh m4auto
```

This keeps the display's signal alive but does not change the picture size: 1920x720, the full-size animation, camera and map need the full installation. `sh install.sh` later adds the rest.

Then restart the unit (`reboot`). Coding: `CID_DISPLAY_RES` 1920x720, `CID_DISPLAY_SIZE` 10.25, `STARTUP_TYPE` animation.

- `sh status.sh` - what is installed and what the start service did at the last start
- `sh uninstall.sh` - puts everything back to BMW's state (before going back to the 8.8" display); `sh uninstall.sh map`, `videoapp` or `m4auto` - only that part
- `sh m4auto.sh off` / `on` - switches the start service off and on, for a test

Rules: all or nothing (everything is checked and prepared first, then files are only renamed), and nothing is restarted. With an unknown version of `panel` nothing is changed; with an unknown version of `videoapp` or `map` that part is skipped.
After a software update of the unit, check `status.sh` and install again if needed.

## Build and tests (WSL)

`python3 -I build.py`, then `bash tests/install_test.sh` (37 cases, including write errors halfway through). On BusyBox 1.18 (image `gauge-entrynav2-tc`): `BB=<folder with the applets> bash tests/install_test.sh <folder>/sh`.

Status: the individual parts work in the car. **The installer itself has only been tested on a simulated file system.** Not verified: camera guide lines, touch on the map, longer sleep of the car.

## License

The project is free of charge: [PolyForm Noncommercial 1.0.0](LICENSE.md). You may use, change and share it, but you may not make money from it (no selling, no use in paid services).
The license does not cover BMW's software (which is not part of this project) or the C library built into `m4mgu` (eglibc, LGPL 2.1).
