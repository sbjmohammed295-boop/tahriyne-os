# Tahriyne OS Zellige

نسخة خفيفة من Tahriyne OS: Debian bookworm، LXQt تحت Openbox، سطح مكتب كحل
بالبنفسجي ديالك، Wine باش تشغّل برامج ويندوز، أندرويد من المتجر، ووكيل AI
داخل النظام كيعرض الأمر قبل ما ينفّذو.

A light Debian live system with a dark zellige desktop, Windows programs
through Wine, Android through Waydroid, and an AI agent that lives inside the
system. Built with `live-build` from the configuration in this branch and
published as one ISO.

| | |
| --- | --- |
| Base | Debian 12 (bookworm), kernel 6.1 amd64, live, hybrid BIOS+UEFI |
| Desktop | LXQt 1.2 + Openbox, with the Zellige bar, rail and HUD drawn by `tahriyne-zellige-shell` |
| Look | near-black surfaces (#060608), one accent (#A855F7), zero corner radius, 1px hairlines, corner brackets, zellige wallpaper |
| Language | Arabic (ar_MA.UTF-8) by default, French and English as fallbacks, RTL |
| Windows | Wine 8.0 (`wine`, `wine64`), `.exe` opens with `tahriyne-exe` |
| Android | Waydroid, installed from the store on click, not in the image |
| Agent | `tahriyne-agent` (terminal) and `tahriyne-agent-ui` (window, Super+A) |
| Size | one ISO, under 2 GB, never split |

Other editions live on their own branches and releases: the full XFCE edition
(`main`, `tahriyne-os-latest`) and the two Lite images (`lite`,
`tahriyne-os-lite-amd64-latest` and `tahriyne-os-lite-i386-latest`).

## What is in it

| Layer | Contents |
| --- | --- |
| Base | Debian 12 bookworm, live session, hybrid BIOS+UEFI boot, installer on the same image |
| Desktop | LXQt (pcmanfm-qt, qterminal, lximage-qt, qpdfview, featherpad), Openbox as the window manager, LightDM with autologin for the live user |
| Shell | `tahriyne-zellige-shell`: the top bar (workspaces, live CPU/RAM/NET, agent and firewall state, clock with the Arabic date), the 60 px rail on the left, and the SYSTEM / AGENT / PROCESSES HUD on the desktop. Everything it shows is read from the machine |
| Theme | `Tahriyne-Zellige` for GTK3, an Openbox decoration in the same palette, a qt5ct colour scheme for Qt apps, the zellige wallpaper (2560×1440) |
| Windows | Wine 8.0 and winetricks. `tahriyne-exe file.exe` runs or installs a Windows program; double-clicking a `.exe` does the same |
| Android | The store entry installs Waydroid from repo.waydro.id (key pinned by fingerprint), enables `waydroid-container`, and downloads the Android image on first run |
| Agent | `tahriyne-agent` in any terminal, `tahriyne-agent-ui` as a window with the console beside the panel, `Super+A` to open it |
| Store | Tahriyne Store with 63 free programs, Arabic RTL, one button each: the usual apps plus أدوات (communication, VPN, development, security, forensics, encryption, Android) |
| Security | ufw (deny in, allow out), unattended security upgrades, AppArmor, needrestart, apt-listchanges |
| Hardware | NetworkManager, Blueman, PulseAudio + Pavucontrol, the same firmware set as the other editions |

## The agent

The feature this edition exists for. It is a real program, not a mockup:

    tahriyne-agent                          # interactive, in any terminal
    tahriyne-agent "شحال من مساحة باقية؟"     # one request
    tahriyne-agent --self-test              # prove the approval gate, offline
    tahriyne-agent --set-key sk-…           # use your own OpenAI-compatible key

How it behaves, and why:

1. **It never runs anything by itself.** The model answers with JSON — a short
   answer in Darija, and at most one shell command with a reason. The agent
   prints the command, the reason and a risk line, and waits. `نعم` runs it,
   anything else does not.
2. **The risk line is computed locally**, in `agent_core.py`, from the command
   itself: `rm -rf`, `mkfs`, `dd of=/dev/…`, `curl | sh`, `chmod 777` and the
   rest of that family come out `high` whatever the model claims. The model's
   own risk word can only raise the level, never lower it.
3. **Free by default.** With no key it uses a free, no-account endpoint
   (`text.pollinations.ai`). That endpoint allows about 30 replies a day per
   network, and it says so when the limit is hit. With a key — any
   OpenAI-compatible provider — it uses yours instead: `--set-key`, or edit
   `~/.config/tahriyne/agent.json` (`base_url`, `model`, `api_key`).
4. **It speaks Darija** because the system prompt asks for Moroccan Darija, and
   because the interface around it is Arabic.

The window (`tahriyne-agent-ui`) is the same engine: request in Darija, the
command in a bordered block, risk badges, the reason, a three-step plan, and
شغل / وقف. The command reaches the shell only when you press شغل.

## What it does not do

- **Heavy Windows programs will not run.** Wine runs small and medium Windows
  software; Photoshop, modern Adobe apps and anything needing a recent .NET or
  DirectX 12 stack will fail or crawl. Installers that demand kernel drivers
  will not work at all.
- **Heavy Android games will not run well.** Waydroid on 8 GB with an AMD
  integrated GPU is usable for messaging and light apps, not for games.
- **The agent needs the network.** Everything else on the system works offline.
- **No Secure Boot signing.** Boots on UEFI with Secure Boot off, or on BIOS.
- **Nothing here has been run on real hardware.** The image is built and booted
  in QEMU in CI — see the release for the screenshot of that boot — but the
  first boot on his machine is still the real test.

## Verified in CI

The image is not only built by CI, it is started by CI. On 2027-01-01, run
`53166816917` on commit `1c668c2`:

| Check | Result |
| --- | --- |
| ISO | `tahriyne-os-zellige.iso`, 1,886,568,448 bytes (1.76 GiB), one file, under the 2 GB cap |
| SHA-256 | `f3d56ffe3a7fbdc2a1217923453e990189a2ab04cc05c84e34856c5ae4e6b4b3` |
| Boot | the image started in QEMU (2 vCPU, 2 GB, software CPU), Debian live came up, LightDM logged the live user in, and the LXQt session started |
| Window manager | `openbox` running, reported by the image itself in the session report |
| Desktop | `zellige-desktop.png` — bar, rail, HUD, wallpaper, Arabic date |
| Agent window | `zellige-agent.png` — the agent window open on that desktop, a real shell prompt beside the panel |
| Store | the 63-entry catalogue renders, Arabic RTL, the new Android / forensics / encryption categories present |

How the boot test works: `.ci/build-and-publish.sh` starts the finished ISO in
QEMU with a serial console, waits for the desktop (a marker line on the serial
port, or the bar's accent colour seen in a framebuffer dump), screenshots it,
and uploads the screenshots and the serial log next to the image. When a serial
console is attached the image also opens the agent window once and prints a
session report — window manager, processes, window list, strut, the agent's own
log — so the claim "the desktop is up" comes with evidence from the machine.

What the boot test does **not** cover: Wine running a real installer, Waydroid
(a 1 GB image download and kernel modules), the agent's live model call, and
any real hardware. Those are the next four tests, and the first one is his.

## Build it yourself

On Debian/Ubuntu, as root, with ~14 GB free disk, network, and live-build
**20230502** (bookworm's):

    sudo apt install live-build debootstrap xorriso squashfs-tools isolinux \
        syslinux-common syslinux-efi syslinux grub-pc-bin grub-efi-amd64-bin \
        mtools dosfstools rsync cpio zstd
    sudo ./build.sh

The CI does the same through `.ci/build-and-publish.sh`, then boots the result
in QEMU, screenshots the desktop, and publishes the image with that screenshot
next to it.

## Flash it

8 GB USB stick or larger. **Everything on the stick is erased.**

    sha256sum -c SHA256SUMS
    sudo dd if=tahriyne-os-zellige.iso of=/dev/sdX bs=4M status=progress oflag=sync

Or balenaEtcher / Rufus in DD mode. The live session logs in as `user` with no
password and goes straight to the desktop. `Super+A` opens the agent,
`Super+Return` a terminal, `Super+F` the files, `Super+S` the store.

## Licences

Debian packages keep their own licences (`/usr/share/doc/*/copyright`).
Waydroid is GPL-3.0/Apache-2.0 from repo.waydro.id. Wine is LGPL-2.1+.
The theme, the shell, the agent, the store and the wallpaper in this repository
are original work made for this project. The Android system image Waydroid
downloads is Google's, under its own terms, and is not part of this ISO.
