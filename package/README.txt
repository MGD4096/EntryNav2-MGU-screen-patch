MGU 10.25" display (LG 9826390, 1920x720) on the BMW EntryNav2 head unit (Alpine, FR21.0, software 002_170)

Unit:     tar in /tmp, then
              cd /tmp && rm -rf MguDisplay && tar -xf MguDisplay.tar && cd MguDisplay && sh install.sh
          then restart the unit (reboot). Nothing is restarted by the scripts.
Coding:   CID_DISPLAY_RES 1920x720, CID_DISPLAY_SIZE 10.25, STARTUP_TYPE animation
Look:     sh status.sh
Undo:     sh uninstall.sh          (before another display is used; or: sh uninstall.sh map)

The installer changes the unit's own files byte by byte and only when their md5 sums are the known ones, so it does
nothing on a unit with other software. The service changes the RAM of the display processor (M4) at every start,
never a flash memory. After 3 starts in a row that did not live 30 seconds it switches itself off:
sh m4auto.sh on switches it on again, sh m4auto.sh off switches it off by hand.
A software update of the unit may put BMW's files back: install again if status.sh shows them.
Private use at your own risk. Check the guide lines of the rear camera before you rely on them.

Free of charge, noncommercial use only: PolyForm Noncommercial 1.0.0, https://polyformproject.org/licenses/noncommercial/1.0.0
(not the C library inside m4mgu: eglibc, LGPL 2.1)
Required Notice: Copyright (c) 2026 MguDisplay author
