# Tahriyne OS Lite 1.0 « Atlas »

A second edition, alongside the full Tahriyne OS — not a replacement for it.
Same Debian bookworm base, same theme, same store, a lighter desktop, and two
architectures so old machines can run it.

    LB_ARCH=amd64  ->  tahriyne-os-lite-1.0-atlas-amd64.iso   (2-8 GB machines)
    LB_ARCH=i386   ->  tahriyne-os-lite-1.0-atlas-i386.iso    (old 32-bit machines)

Each publishes to its own release:

    tahriyne-os-lite-amd64-latest
    tahriyne-os-lite-i386-latest

The full edition keeps its own release (`tahriyne-os-latest`) and is not touched
by this tree: separate directory, separate config, separate tags.

## What is in it

| Layer | Contents |
| --- | --- |
| Base | Debian 12 bookworm, live, hybrid BIOS+UEFI, 686 kernel on i386 and amd64 kernel on amd64 |
| Desktop | LXQt 1.2 with Openbox, LightDM greeter |
| Theme | Tahriyne-Dark for GTK apps, the same palette for Qt through qt5ct, an Openbox decoration in the same colours, his wallpaper and logo |
| Apps | Firefox ESR, PCManFM-Qt, QTerminal, FeatherPad, LXImage-Qt, qpdfview, mpv, Xarchiver |
| Store | The same Tahriyne Store (GTK3), 13 free apps, one-button install from the repositories |
| Hardware | NetworkManager + nm-tray, Blueman, PulseAudio + Pavucontrol, the same firmware set as the full edition |
| Security | ufw (deny in, allow out), unattended security upgrades, AppArmor, needrestart, apt-listchanges |
| Not included | Waydroid (Android), the XFCE stack, `fonts-noto-extra` |

## Why LXQt, and what it costs

XFCE is ~400-450 MB idle; LXQt with Openbox is roughly 300 MB, which matters on
a 1-2 GB machine. The trade is visible and deliberate:

- The window decoration is Openbox's, not XFWM4's: square corners, no traffic
  lights. It carries his colours, not his window shapes.
- Qt apps are styled through qt5ct with the Tahriyne palette; GTK apps (Firefox,
  the store, file dialogs) get the real Tahriyne-Dark theme.
- `fonts-noto-extra` is gone (326 MB). Latin, Arabic, Greek, Cyrillic and emoji
  coverage stays; CJK and Indic scripts fall back to whatever the app brings.

## Honest limits

1. **The browser is the bottleneck, not the system.** On 1 GB, Firefox with a
   modern site is slow on any distribution. The desktop, the files, the PDF
   reader, video playback and the store are fine.
2. **i386 uses the non-PAE 686 kernel** so it boots on the widest range of old
   CPUs. The cost is no NX bit on machines that only have PAE, which is weaker
   against some exploits. `linux-image-686-pae` is one line away in the kernel
   flavour if he would rather have the security.
3. **No Android.** Waydroid is not in this edition; the full one has it.
4. **Nothing here has been booted.** The tree is configured and its package
   names are verified against both architectures, but no image has been built or
   run yet.
5. **32-bit support has an expiry date.** Debian bookworm is the last release
   where i386 is a first-class architecture; the next edition will need a
   different plan for 32-bit machines.

## Verified

| Check | Result |
| --- | --- |
| Package names | all 60 exist in bookworm `main` / `non-free-firmware` on **amd64 and i386** |
| LXQt stack on i386 | lxqt-core, lxqt-session, lxqt-panel, lxqt-config, lxqt-runner, pcmanfm-qt, qterminal, openbox, qt5ct, lxqt-themes all present |
| Browser on i386 | firefox-esr 140.12.0esr present for i386 |
| Kernel | `linux-image-686` and `linux-image-686-pae` present for i386; `amd64` flavour for amd64 |
| Firmware on i386 | firmware-iwlwifi, realtek, atheros, misc-nonfree all present |
| Hooks and scripts | `sh -n` clean; `auto/config` builds the right `lb config` line for each arch |
| CI | the publish logic driven with a stub `gh` for both architectures: separate tags, separate assets |

## Build

    sudo apt install live-build debootstrap xorriso squashfs-tools isolinux \
        syslinux-common syslinux-efi syslinux grub-pc-bin grub-efi-amd64-bin \
        mtools dosfstools rsync cpio zstd
    sudo LB_ARCH=amd64 ./build.sh
    sudo LB_ARCH=i386  ./build.sh

`lb --version` must report 20230502 (Debian bookworm's) — `auto/config` uses
options older and newer generations do not all accept. The GitHub workflow
installs that version itself, the same way the full edition's does.

On GitHub: `.github/workflows/build-lite.yml` builds both architectures in a
matrix on a push to the `lite` branch or a manual run, and publishes each to its
own rolling release. Zero cost on a private repo within the free monthly
allowance.
