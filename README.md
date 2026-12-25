# Tahriyne OS 1.0 « Atlas »

A Debian bookworm live system with a dark, purple-accented desktop, the
Tahriyne theme, an Arabic-first interface, a store that installs 53 free
programs and tools with one button, and, in the full edition, Android apps
through Waydroid. Built with `live-build` from
the configuration in this repository, and published as three bootable images.

Two editions, three images:

| Edition | Desktop | Architecture | For |
| --- | --- | --- | --- |
| **Full** | XFCE 4.18 + Plank + Waydroid | amd64 | 4 GB and up, Android apps included |
| **Lite 64-bit** | LXQt 1.2 + Openbox | amd64 | 2-8 GB machines, no Android |
| **Lite 32-bit** | LXQt 1.2 + Openbox | i386 (686 kernel) | old 32-bit machines |

## Download

| Edition | File | Size | Release |
| --- | --- | --- | --- |
| Full | `tahriyne-os.iso` | 1,849,540,608 bytes (1.72 GiB) | [tahriyne-os-latest](https://github.com/sbjmohammed295-boop/tahriyne-os/releases/tag/tahriyne-os-latest) |
| Lite 64-bit | `tahriyne-os-lite-1.0-atlas-amd64.iso` | 1,716,240,384 bytes (1.60 GiB) | [tahriyne-os-lite-amd64-latest](https://github.com/sbjmohammed295-boop/tahriyne-os/releases/tag/tahriyne-os-lite-amd64-latest) |
| Lite 32-bit | `tahriyne-os-lite-1.0-atlas-i386.iso` | 1,543,503,872 bytes (1.44 GiB) | [tahriyne-os-lite-i386-latest](https://github.com/sbjmohammed295-boop/tahriyne-os/releases/tag/tahriyne-os-lite-i386-latest) |

Every release carries a `SHA256SUMS` file next to the image. Check the download
before writing it to a stick:

    sha256sum -c SHA256SUMS

Each image is a single file, under GitHub's 2 GiB limit per release asset, so
there is nothing to reassemble.

## What it looks like

**These are design previews, not screenshots.** They are the theme and store
rendered from the same assets the image installs, on a mock desktop. Nobody has
booted the system yet (see *Status* below), so there is no real screenshot to
show.

The theme, in its four variants - Dark is the default:

| Dark | Light |
| --- | --- |
| ![Dark theme](docs/previews/theme-dark.png) | ![Light theme](docs/previews/theme-light.png) |
| **Hacker** | **Cinematic** |
| ![Hacker theme](docs/previews/theme-hacker.png) | ![Cinematic theme](docs/previews/theme-cinematic.png) |

The store, 53 free programs and tools, one button each, no account and no payment:

| All programs | Search |
| --- | --- |
| ![Store, all programs](docs/previews/store-all.png) | ![Store, searching for pdf](docs/previews/store-search.png) |
| **Video category** | **Android, full edition only** |
| ![Store, video category](docs/previews/store-video.png) | ![Store, Android category with Waydroid](docs/previews/store-android.png) |

## Status, honestly

- **Nothing here has been booted.** All three images are built and published by
  CI on GitHub runners; none has been started on real hardware. Treat the first
  boot as the real test, and the first install from the store as the second.
- It is **Debian 12 bookworm** underneath. Security updates come from Debian -
  through `unattended-upgrades`, limited to the security pockets - not from this
  project. Nothing here is a fork of Debian or a new package archive, apart from
  Waydroid in the full edition, which comes from repo.waydro.id.
- The theme, the store, the dock, the wallpapers and the packaging are the
  original work in this repository. The rest of the system is Debian.
- No Secure Boot signing: the images boot on UEFI with Secure Boot off, or after
  enrolling your own keys, and on BIOS.

## What is in the full edition

| Layer | Contents |
| --- | --- |
| Base | Debian 12 (bookworm), kernel 6.1 amd64, hybrid BIOS+UEFI boot, live session with persistence support |
| Desktop | XFCE 4.18, XFWM4 with the Tahriyne window decoration, Plank dock, LightDM greeter |
| Theme | `Tahriyne-Dark` (GTK3 + GTK4), `Tahriyne` icon theme, 2560×1440 wallpaper, purple T logo, signature |
| Apps | Firefox ESR, Thunar, Mousepad, Ristretto, Parole, Atril, File Roller, Xfce4 Terminal, Task Manager, Screenshooter, Archive plugin, Settings Manager |
| Store | Tahriyne Store: a curated catalogue of 53 free programs and tools (an "أدوات" section covers communication, VPN, development, security, editing), installed from the Debian repositories with one button, no account, no payment. Nothing from the catalogue is preinstalled. |
| Android | Waydroid from repo.waydro.id (whatever the archive currently publishes; 1.6.3 at the time of writing), `binder_linux` loaded at boot, `waydroid-container` enabled, launcher and setup entry in the menu. `waydroid-sensors` is deliberately not installed: it needs `libsensorfw-qt5-plugins`, which bookworm does not have, and it would fail the whole transaction. |
| Hardware | NetworkManager (wifi + ethernet), Bluetooth (blueman), PulseAudio + Pavucontrol, firmware-iwlwifi / realtek / atheros / misc-nonfree |
| Security | ufw enabled (deny incoming, allow outgoing), unattended-upgrades limited to security pockets, AppArmor enabled, needrestart, apt-listchanges |
| Locale | Arabic UI by default (ar_MA.UTF-8, French and English as fallbacks), French AZERTY keyboard with Arabic as second layout, Africa/Casablanca timezone, Arabic and Noto fonts installed |
| Installer | Debian installer (graphical) on the ISO, which offers full-disk encryption (LUKS) during partitioning |

### Why XFCE and not GNOME

The target is a 4 GB machine, so idle RAM decides the desktop:

| Desktop | Idle RAM, approximate | Verdict on 4 GB |
| --- | --- | --- |
| XFCE 4.18 + Plank | ~350-450 MB | leaves ~3.5 GB for Firefox and Waydroid |
| GNOME Shell | ~900 MB-1.2 GB | leaves ~2.8 GB, and Android in a container on top of that is uncomfortable |
| KDE Plasma | ~700 MB-900 MB | workable, heavier than needed for the same result |

These are published/typical figures, not measurements taken on this image. XFCE
also keeps the mockup's look: XFWM4 draws its own decorations, so the three
round buttons are real theme assets rather than a client-side-decoration hack,
and Plank gives the floating dock.

## What is in the Lite editions

| Layer | Contents |
| --- | --- |
| Base | Debian 12 bookworm, live, hybrid BIOS+UEFI; amd64 kernel on amd64, 686 (non-PAE) kernel on i386 |
| Desktop | LXQt 1.2 with Openbox, LightDM greeter, Arabic interface by default |
| Theme | Tahriyne-Dark for GTK apps, the same palette for Qt through qt5ct, an Openbox decoration in the same colours, the wallpaper and logo |
| Apps | Firefox ESR, PCManFM-Qt, QTerminal, FeatherPad, LXImage-Qt, qpdfview, mpv, Xarchiver |
| Store | The same Tahriyne Store (GTK3), 53 free programs and tools, one-button install |
| Hardware | NetworkManager + nm-tray, Blueman, PulseAudio + Pavucontrol, the same firmware set as the full edition |
| Security | ufw (deny in, allow out), unattended security upgrades, AppArmor, needrestart, apt-listchanges |
| Not included | Waydroid (Android), the XFCE stack, `fonts-noto-extra` |

LXQt with Openbox idles around 300 MB against XFCE's ~400-450 MB, which is the
point on a 1-2 GB machine. The trade is visible: the window decoration is
Openbox's, square, in the Tahriyne colours but not the Tahriyne shapes.

## Honest limits

Read this before flashing anything.

1. **The store's install button has not been pressed on a running image.** The
   catalogue, the packages and the command are verified, but nobody has yet
   installed an app from it inside a booted Tahriyne OS. Treat the first install
   as the real test.
2. **Waydroid needs a first-run download.** The full edition ships Waydroid
   itself but not the Android system image (~1 GB, downloaded once by
   `tahriyne-waydroid-setup`). Until then the Android launcher explains what to do.
   If the firewall step could not be applied at build time, 
   `/usr/share/tahriyne/security-defaults-incomplete` lists what failed; the
   image is still produced and the file says what to re-apply. If Waydroid could
   not be installed at build time, the hook writes
   `/usr/share/tahriyne/waydroid-unavailable` with the reason, removes the
   launchers that would point at nothing, and the build still produces an image:
   a missing Android is a documented limitation, a dead ISO is not.
3. **Waydroid on 4 GB is unproven.** Android in an LXC container plus Firefox is
   a lot for 4 GB. It should run; nobody has measured it on that machine yet.
4. **Full-disk encryption is offered by the installer, not forced.** The live
   session itself is unencrypted (that is how live images work). Choose the
   encrypted guided partitioning in the installer.
5. **The GTK4 stylesheet is not validated.** GTK3 is; no GTK4 runtime was
   available while building, so the GTK4 file is written against the documented
   API and unverified in a real GTK4 app.
6. **Waydroid comes from a third-party archive** (repo.waydro.id) signed by a
   single key. The build pins its fingerprint and stops if it does not match, but
   it is not Debian, so it gets no Debian security updates.
7. **No Secure Boot signing.** The images boot on UEFI with Secure Boot off (or
   after enrolling your own keys), and on BIOS.
8. **No image has been booted, and no hardware has been touched.** See *Status*.
9. **32-bit support has an expiry date.** Debian bookworm is the last release
   where i386 is a first-class architecture; the next edition will need a
   different plan for 32-bit machines.

## The store

`/usr/local/bin/tahriyne-store`, a GTK3 window in his colours, plus
`/usr/share/tahriyne/store/catalogue.json`. Arabic interface laid out right to
left, categories, search, and one button per app. Installed apps are detected with `dpkg-query` and their button reads
"Installé" and is disabled.

How an install works, exactly:

    pkexec /bin/sh -c "apt-get update -qq && DEBIAN_FRONTEND=gnome apt-get install -y <packages>"

`pkexec` asks for the administrator password through polkit's standard
`org.freedesktop.policykit.exec` action (kept for the session), then apt
installs from the repositories already configured on the image. No account, no
download server of ours, nothing paid.

Catalogue, with the package name that actually installs and the download size
of the full dependency closure measured against the bookworm `Packages` index
(the real download is smaller for anything the image already has):

| App | Replaces | Package | Licence | Download |
| --- | --- | --- | --- | --- |
| GIMP | Photoshop | `gimp` | GPL-3.0+ | ≈ 142 MB |
| Krita | Photoshop | `krita` | GPL-2.0+ | ≈ 193 MB |
| Inkscape | Illustrator | `inkscape` | GPL-2.0+ | ≈ 112 MB |
| Kdenlive | Premiere Pro | `kdenlive` | GPL-3.0+ | ≈ 383 MB |
| Shotcut | Premiere Pro | `shotcut` | GPL-3.0+ | ≈ 225 MB |
| OBS Studio | — | `obs-studio` | GPL-2.0+ | ≈ 173 MB |
| DaVinci Resolve | Premiere Pro | manual download | proprietary, free | ≈ 3 GB |
| LibreOffice | Microsoft Office | `libreoffice` | MPL-2.0 | ≈ 219 MB |
| LibreOffice Draw | — | `libreoffice-draw` | MPL-2.0 | ≈ 152 MB |
| PDF Arranger | Acrobat (assembling) | `pdfarranger` | GPL-3.0+ | ≈ 80 MB |
| Okular | Acrobat Reader | `okular` | GPL-2.0+ | ≈ 215 MB |
| Xournal++ | — | `xournalpp` | GPL-2.0+ | ≈ 75 MB |
| VLC | — | `vlc` | GPL-2.0+ | ≈ 139 MB |

DaVinci Resolve is the one entry that cannot install itself: it is free of
charge but proprietary, and Blackmagic requires an account and a manual
download. The store says so and opens their page; it does not pretend.

---

## What was verified

| Check | Result |
| --- | --- |
| GTK3 stylesheet parses | 0 errors, checked with GTK3's own `CssProvider` |
| Window decoration renders | composed preview: three round traffic lights, correct states |
| Wallpaper | 2560×1440 PNG, inspected by eye |
| Theme package | `dpkg-deb` builds, 119 entries, 2.6 MB |
| Every package name in the lists | present in bookworm `main` or `non-free-firmware` (Waydroid excepted: checked against repo.waydro.id), on amd64 and on i386 |
| live-build options in `auto/config` | all present in live-build 20230502 |
| Hook and script syntax | `sh -n` / `bash -n` clean on every hook and helper script |
| Waydroid resolution | `apt-get -s install waydroid` against bookworm + repo.waydro.id resolves and picks 1.6.3; adding `waydroid-sensors` fails on `libsensorfw-qt5-plugins`, which is why it is not installed |
| Dock launchers | all nine point at desktop files that exist in the actual bookworm packages (XFCE 4.18 renamed four of them to `org.xfce.*`) |
| Waydroid hook failure paths | key download failure, wrong fingerprint and a failed `apt-get install` each leave a marker, remove the dead entries and exit 0 |
| ISO rename hook | driven the way live-build runs it (cwd = `binary/`) in five cases: renames where it can, warns where it cannot, exits 0 every time |
| Store catalogue | 53 entries; every `apt` package exists in the bookworm index and all of its direct dependencies resolve there, on amd64 and i386 |
| Store app | runs; rendered and inspected in all three states (all apps, a category, a search) |
| Full image | built and published by CI: 1,849,540,608 bytes, booted by nobody |
| Lite images | built and published by CI: amd64 1,716,240,384 bytes, i386 1,543,503,872 bytes, booted by nobody |

The images are built on GitHub runners by `.ci/build-and-publish.sh` and
`.ci/build-and-publish-lite.sh`, which pin live-build to Debian bookworm's
20230502 (the Ubuntu runners ship a different generation that rejects options
this configuration uses), build, checksum, and publish to the rolling releases.

---

## Build it yourself

On a Debian/Ubuntu machine, as root, with ~12 GB free disk and network, and
live-build **20230502** (Debian bookworm's; `auto/config` uses options that
older and newer generations do not all accept - check with `lb --version`):

    sudo apt install live-build debootstrap xorriso squashfs-tools isolinux \
        syslinux-common syslinux-efi syslinux grub-pc-bin grub-efi-amd64-bin \
        mtools dosfstools rsync cpio zstd
    sudo ./build.sh                                    # full edition
    sudo LB_ARCH=amd64 ./build.sh                      # Lite, 64-bit
    sudo LB_ARCH=i386  ./build.sh                      # Lite, 32-bit

Only the theme package can be built without root:

    bash packaging/build-theme-deb.sh        # -> dist/tahriyne-theme_1.0_all.deb

### How CI publishes

The workflows are deliberately tiny. `.github/workflows/build-iso.yml` (14
lines) runs `.ci/build-and-publish.sh` on a push to `main` or on a manual run;
`.github/workflows/build-lite.yml` runs `.ci/build-and-publish-lite.sh` for
amd64 and i386. All the work lives in those plain scripts, because the workflow
file is the one file a token without the `workflow` scope cannot push.

The scripts free disk space, install Debian bookworm's live-build 20230502,
build, checksum, and publish to the rolling release for their edition and
architecture - `tahriyne-os-latest`, `tahriyne-os-lite-amd64-latest`,
`tahriyne-os-lite-i386-latest`. They never touch each other's releases.

Zero-cost notes, since this matters: on a private repo GitHub Free includes
$12/month of compute (~2,000 Linux minutes) and 500 MB of artifact storage; one
image build is roughly 20-40 minutes. Images are not uploaded as workflow
artifacts (500 MB cannot hold them); release assets are free but each file must
be under 2 GiB, which is why the scripts split only above that limit.

---

## Flash it

You need an 8 GB or larger USB stick. **Everything on the stick is erased.**

Check the download first, then write it. With balenaEtcher, or Rufus in **DD
mode** (not ISO mode), pick the `.iso` file and flash. On Linux (replace `sdX`
with your stick, check with `lsblk`):

    sudo dd if=tahriyne-os.iso of=/dev/sdX bs=4M status=progress oflag=sync

Boot the machine from the stick (F12 / F2 / Del at power-on, depending on the
machine), and pick the live session first, before installing anything. The
installer on the stick can put the system on the disk, with encryption if you
choose it.

Default live session: user `user`, password `live`.

---

## Licences

- Debian packages: their own licences, all in the image's
  `/usr/share/doc/*/copyright`. Everything from `main` is DFSG-free;
  `non-free-firmware` holds redistributable wifi/GPU firmware blobs.
- Waydroid: GPL-3.0 / Apache-2.0, from repo.waydro.id.
- Inter and JetBrains Mono: SIL Open Font License 1.1.
- The Tahriyne theme, icons, wallpaper, logo and signature in this repository:
  original work made for this project.
- The Android system image Waydroid downloads is Google's, under its own terms;
  it is not part of this image.

Nothing in the image is unlicensed.

---

## Next milestone

Remove as well as install, screenshots and descriptions per app in the store,
and a second catalogue section for the apps people ask for that are not in
Debian (Flatpak would cover those, at the cost of a second package source).
