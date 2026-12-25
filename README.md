# Tahriyne OS 1.0 « Atlas »

A Debian bookworm live image with a dark, purple-accented XFCE desktop, the
Tahriyne theme, and Android apps through Waydroid. Built with `live-build`
from the configuration in this repository.

    build.sh                 one-command ISO build (needs root)
    auto/config              live-build options: bookworm, amd64, hybrid ISO
    config/package-lists/    what goes in the image
    config/hooks/            branding, theme, Waydroid, security, cleanup
    config/includes.chroot/  theme, icons, wallpaper, dock, panel config, scripts
    packaging/               builds tahriyne-theme_1.0_all.deb from the same tree
    theme-src/               generators for the theme assets (CSS, PNGs, wallpaper)
    .github/workflows/       builds ISO + theme package on GitHub runners

---

## What is in the image

| Layer | Contents |
| --- | --- |
| Base | Debian 12 (bookworm), kernel 6.1 amd64, hybrid BIOS+UEFI boot, live session with persistence support |
| Desktop | XFCE 4.18, XFWM4 with the Tahriyne window decoration, Plank dock, LightDM greeter |
| Theme | `Tahriyne-Dark` (GTK3 + GTK4), `Tahriyne` icon theme, 2560×1440 wallpaper, purple T logo, signature |
| Apps | Firefox ESR, Thunar, Mousepad, Ristretto, Parole, Atril, File Roller, Xfce4 Terminal, Task Manager, Screenshooter, Archive plugin, Settings Manager |
| Store | Tahriyne Store: a curated catalogue of 13 free programs, installs from the Debian repositories with one button, no account, no payment. Nothing from the catalogue is preinstalled. |
| Android | Waydroid from repo.waydro.id (whatever the archive currently publishes; 1.6.3 at the time of writing), `binder_linux` loaded at boot, `waydroid-container` enabled, launcher and setup entry in the menu. `waydroid-sensors` is deliberately not installed: it needs `libsensorfw-qt5-plugins`, which bookworm does not have, and it would fail the whole transaction. |
| Hardware | NetworkManager (wifi + ethernet), Bluetooth (blueman), PulseAudio + Pavucontrol, firmware-iwlwifi / realtek / atheros / misc-nonfree |
| Security | ufw enabled (deny incoming, allow outgoing), unattended-upgrades limited to security pockets, AppArmor enabled, needrestart, apt-listchanges |
| Locale | French UI and French keyboard by default, Africa/Casablanca timezone, Arabic and Noto fonts installed |
| Installer | Debian installer (graphical) on the ISO, which offers full-disk encryption (LUKS) during partitioning |

### Why XFCE and not GNOME

The target is a 4 GB machine, so idle RAM decides the desktop:

| Desktop | Idle RAM, approximate | Verdict on 4 GB |
| --- | --- | --- |
| XFCE 4.18 + Plank | ~350-450 MB | leaves ~3.5 GB for Firefox and Waydroid |
| GNOME Shell | ~900 MB-1.2 GB | leaves ~2.8 GB, and Android in a container on top of that is uncomfortable |
| KDE Plasma | ~700 MB-900 MB | workable, heavier than needed for the same result |

These are published/typical figures, not measurements taken on this image (see
*What I verified*). XFCE also keeps the mockup's look: XFWM4 draws its own
decorations, so the three round buttons are real theme assets rather than a
client-side-decoration hack, and Plank gives the floating dock.

---

## Honest limits

Read this before flashing anything.

1. **The store's install button has not been pressed on a running image.** The
   catalogue, the packages and the command are verified (see *The store*), but
   nobody has yet installed an app from it inside a booted Tahriyne OS, because
   the image is not built. Treat the first install as the real test.
2. **Waydroid needs a first-run download.** The image ships Waydroid itself but
   not the Android system image (~1 GB, downloaded once by
   `tahriyne-waydroid-setup`). Until then the Android launcher explains what to do.
   If the firewall step could not be applied at build time (ufw inside a build
   chroot), `/usr/share/tahriyne/security-defaults-incomplete` lists what
   failed; the image is still produced and the file says what to re-apply.
   If Waydroid could not be installed at build time, the hook writes
   `/usr/share/tahriyne/waydroid-unavailable` with the reason, removes the
   launchers that would point at nothing, and the build still produces an image:
   a missing Android is a documented limitation, a dead ISO is not.
3. **Waydroid on 4 GB is unproven.** Android in an LXC container plus Firefox is
   a lot for 4 GB. It should run; nobody has measured it on that machine yet.
4. **Full-disk encryption is offered by the installer, not forced.** The live
   session itself is unencrypted (that is how live images work). Choose the
   encrypted guided partitioning in the installer.
5. **The GTK4 stylesheet is not validated.** GTK3 is (see below); no GTK4
   runtime was available while building, so the GTK4 file is written against the
   documented API and unverified in a real GTK4 app.
6. **Waydroid comes from a third-party archive** (repo.waydro.id) signed by a
   single key. The build pins its fingerprint and stops if it does not match, but
   it is not Debian, so it gets no Debian security updates.
7. **No Secure Boot signing.** The image boots on UEFI with Secure Boot off (or
   after enrolling your own keys), and on BIOS.
8. **No ISO has been produced from this tree yet.** The configuration is
   validated as far as it can be without root; the image itself is unbuilt.
   Build it with `./build.sh` (root) or the GitHub workflow before flashing.
9. **Not tested on hardware.** Nothing here has been booted on a Lenovo or any
   other machine.

---

## The store

`/usr/local/bin/tahriyne-store`, a GTK3 window in his colours, plus
`/usr/share/tahriyne/store/catalogue.json`. Categories, search, and one button
per app. Installed apps are detected with `dpkg-query` and their button reads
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
| Kdenlive | Premiere Pro | `kdenlive` | GPL-2.0+ | ≈ 383 MB |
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

## What I verified

| Check | Result |
| --- | --- |
| GTK3 stylesheet parses | 0 errors, checked with GTK3's own `CssProvider` |
| Window decoration renders | composed preview: three round traffic lights, correct states |
| Wallpaper | 2560×1440 PNG, inspected by eye |
| Theme package | `dpkg-deb` builds, 119 entries, 2.6 MB |
| Every package name in the lists | present in bookworm `main` or `non-free-firmware` (Waydroid excepted: checked against repo.waydro.id) |
| live-build options in `auto/config` | all 30 present in live-build 20230502 |
| Hook and script syntax | `sh -n` / `bash -n` clean on all 5 hooks and 3 helper scripts |
| xfconf files | well-formed XML, 4 channels |
| Desktop entries | parse, both have an `Exec` |
| Package names | 63 unique, all present in bookworm `main` / `non-free-firmware` except Waydroid |
| Waydroid resolution | `apt-get -s install waydroid` against bookworm + repo.waydro.id resolves and picks 1.6.3; adding `waydroid-sensors` fails on `libsensorfw-qt5-plugins`, which is why it is not installed |
| Dock launchers | all nine point at desktop files that exist in the actual bookworm packages (XFCE 4.18 renamed four of them to `org.xfce.*`) |
| Waydroid hook failure paths | key download failure, wrong fingerprint and a failed `apt-get install` each leave a marker, remove the dead entries and exit 0 |
| ISO rename hook | driven the way live-build runs it (cwd = `binary/`) in five cases: image in the project root, image in `binary/`, image already named, no image, rename blocked by a directory. Renames where it can, warns where it cannot, exits 0 every time |
| Firewall hook | a failing `ufw` records each failed step in a marker and the hook still exits 0 |
| Store catalogue | 13 entries; every `apt` package exists in the bookworm index and all of its direct dependencies resolve there |
| Store app | runs; rendered and inspected in all three states (all apps, a category, a search); `dpkg-query` state detection confirmed on a package that is installed here |
| Store install command | printed for every entry by the app's own self-test; not executed on a running image |
| ISO | **not built yet.** The machine this was authored on has no real root (see below), so `live-build` could not run. The build path is `./build.sh` on any machine with root, or the GitHub workflow. |

Why there is no ISO in this repository yet: `live-build` needs real root to
chroot and mount. The authoring sandbox only had an unprivileged user
namespace, where just uid 0 is mapped, so `dpkg` cannot `chown` files to system
users (`chown: changing ownership of '/var/mail': Invalid argument` while
installing `base-files`). That is an environment limit, not a configuration
error, but it means the ISO is unproven until someone runs `./build.sh` with
real root. Do that before believing anything about the image.

---

## Build it yourself

On a Debian/Ubuntu machine, as root, with ~12 GB free disk and network, and
live-build **20230502** (Debian bookworm's; `auto/config` uses options that
older and newer generations do not all accept - check with `lb --version`):

    sudo apt install live-build debootstrap xorriso squashfs-tools isolinux \
        syslinux-common syslinux-efi syslinux grub-pc-bin grub-efi-amd64-bin \
        mtools dosfstools rsync cpio zstd
    sudo ./build.sh

The ISO appears in this directory (or `binary/`), named
`tahriyne-os-1.0-atlas-amd64.iso`.

Only the theme package can be built without root:

    bash packaging/build-theme-deb.sh        # -> dist/tahriyne-theme_1.0_all.deb

### Building on GitHub

`.github/workflows/build-iso.yml` is deliberately tiny (14 lines): on a push
to `main` or a manual run it just calls `.ci/build-and-publish.sh`, which frees
disk space, installs the toolchain, builds the theme package and the ISO,
checksums and splits the image, and publishes everything to the rolling
release `tahriyne-os-latest`. Keeping the work in a plain script means the
workflow file - the one file a token without the `workflow` scope cannot push -
almost never has to change.

The runner is Ubuntu, and Ubuntu's own live-build is a different generation:
3.0~a57 rejects `--image-name` and `--updates`, which this configuration uses.
The script therefore installs Debian bookworm's live-build 20230502 (and
`debian-archive-keyring`, which debootstrap needs to verify the bookworm
Release) from deb.debian.org, and stops with an explicit error if `lb --version`
does not report 20230502 before anything is built.

Zero-cost notes, since this matters:

- On a **private** repo, GitHub Free includes $12 USD/month of compute
  (~2,000 Linux minutes) and 500 MB of artifact storage. One ISO build is
  roughly 40-60 minutes, so a handful of builds a month stay inside the free
  allowance. Public repos are free and unlimited.
- The ISO is **not** uploaded as a workflow artifact, because 500 MB of artifact
  storage cannot hold it.
- Release assets are free and have no total-size or bandwidth limit, but each
  file must be **under 2 GiB**. A bookworm XFCE image is close to 3 GB, so the
  workflow splits it into `tahriyne-os.iso.part0`, `.part1`, … Reassemble with:

      cat tahriyne-os.iso.part* > tahriyne-os.iso
      sha256sum -c SHA256SUMS

---

## Flash it

You need an 8 GB or larger USB stick. **Everything on the stick is erased.**

Check the download first:

    sha256sum -c SHA256SUMS

Then write it. On Linux (replace `sdX` with your stick, check with `lsblk`):

    sudo dd if=tahriyne-os.iso of=/dev/sdX bs=4M status=progress oflag=sync

Or use balenaEtcher, or Rufus in **DD mode** (not ISO mode). Ventoy works too:
copy the ISO onto the Ventoy stick.

Boot the machine from the stick (F12 / F2 / Del at power-on, depending on the
machine), pick "Tahriyne OS (live)" for a session without touching the disk, or
"Install" to put it on the disk with encryption.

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
