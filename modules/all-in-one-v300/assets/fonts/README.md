# Fonts (opt-in)

This module does **not** ship fonts and does **not** change system fonts by
default. Fonts are copyrighted; supply your own.

1. Copy your `.ttf`/`.otf` files here
   (`/data/adb/modules/smoothrom300-allinone/assets/fonts/`).
2. Copy a `fonts.xml` **from your own firmware** (usually
   `/system/etc/fonts.xml`) into the same folder and edit the family entries to
   reference your files. Do not invent a fonts.xml.
3. Run `sh /data/adb/modules/smoothrom300-allinone/install-fonts.sh`.
4. Reboot. To revert, delete the module's `system/fonts` folder and reboot.

Fonts only apply when KernelSU's systemless overlay is active for `/system`.
