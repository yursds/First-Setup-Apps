<h1 align="center">
  <img src="docs/title.svg" alt="First Setup: your Ubuntu, ready in a few clicks" width="760">
</h1>

<p align="center">
  <a href="https://github.com/yursds/First-Setup-Apps/actions/workflows/ci.yml"><img src="https://github.com/yursds/First-Setup-Apps/actions/workflows/ci.yml/badge.svg" alt="Bash Script CI"></a>
  <img src="https://img.shields.io/badge/Ubuntu-22.04%20%7C%2024.04%20%7C%2026.04-e95420?logo=ubuntu&logoColor=white" alt="Ubuntu 22.04, 24.04 and 26.04">
</p>

<p align="center">
  Useful applications and a ready-made GNOME desktop, in one small menu.<br>
  <b>You see what everything does, and nothing changes before you confirm.</b>
</p>

<p align="center">
  <img src="docs/demo.gif" alt="Choosing applications and setting up the GNOME desktop from the menu" width="760">
</p>

## Quick start

```bash
sudo apt install git
git clone https://github.com/yursds/First-Setup-Apps.git
cd First-Setup-Apps
./first-setup
```

Choose what to do, tick what you want, read the summary and confirm. If your password is needed, it is asked in the terminal.

## Applications

The recommended ones are already ticked, the ones marked `[OPTIONAL]` or `[ADVANCED]` are not. The summary also shows the extra packages that `apt` needs.

<details>
<summary><b>Show the 23 applications</b></summary>

- System Tools
   - [**htop**](https://htop.dev): Shows running programs, CPU and memory in the terminal
   - [**btop**](https://github.com/aristocratos/btop): Like htop with graphs, also for disk and network
   - [**nvtop**](https://github.com/Syllo/nvtop): Shows how much the graphics card is used
   - [**fastfetch**](https://github.com/fastfetch-cli/fastfetch): Prints a summary of your system in the terminal
   - [**neofetch**](https://github.com/dylanaraps/neofetch): Like fastfetch, for Ubuntu 22.04 and 24.04
   - [**terminator**](https://gnome-terminator.org): Terminal that can be split into several panels
   - [**timeshift**](https://github.com/linuxmint/timeshift): Snapshots of the system, to go back if something breaks [OPTIONAL]
   - [**rclone**](https://rclone.org): Syncs folders with Google Drive, OneDrive and other clouds
- Media and Editing
   - [**vlc**](https://www.videolan.org/vlc/): Plays almost any video and audio file
   - [**gnome-snapshot**](https://gitlab.gnome.org/GNOME/snapshot): Takes photos and videos with the webcam [OPTIONAL]
   - [**cheese**](https://gitlab.gnome.org/GNOME/cheese): Like gnome-snapshot, for Ubuntu 22.04 and 24.04 [OPTIONAL]
   - [**guvcview**](https://guvcview.sourceforge.net): Shows the webcam with resolution and frame rate controls, useful to test USB cameras [OPTIONAL]
   - [**gimp**](https://www.gimp.org): Edits photos and images, similar to Photoshop [OPTIONAL]
   - [**kdenlive**](https://kdenlive.org): Edits videos [OPTIONAL]
- PDF Tools
   - [**krop**](https://arminstraub.com/software/krop): Crops the margins of PDF pages [OPTIONAL]
   - [**pdfarranger**](https://github.com/pdfarranger/pdfarranger): Merges, splits, rotates and reorders PDF pages [OPTIONAL]
- GNOME Extensions
   - [**gnome-shell-extensions**](https://gitlab.gnome.org/GNOME/gnome-shell-extensions): Official set of extensions for the GNOME desktop
   - [**gnome-shell-extension-manager**](https://github.com/mjakeman/extension-manager): Finds, installs and configures extensions
   - [**gnome-tweaks**](https://gitlab.gnome.org/GNOME/gnome-tweaks): More desktop options: fonts, themes, startup apps
- Development Tools
   - [**tree**](https://gitlab.com/OldManProgrammer/unix-tree): Prints the content of a folder as a tree
   - [**gh**](https://cli.github.com): Works with GitHub from the terminal: login, repositories, pull requests
   - [**dconf-editor**](https://gitlab.gnome.org/GNOME/dconf-editor): Edits hidden settings, a wrong value can break the desktop [ADVANCED]
- Extra
   - [**oneko**](http://www.daidouji.com/oneko/): A cat that chases your mouse pointer [OPTIONAL]

</details>

## GNOME desktop

Extensions with their settings, a dark look and, if you want, the [Sweet](https://github.com/EliverLara/Sweet) theme and the [candy-icons](https://github.com/EliverLara/candy-icons) icons (not ticked at first; Sweet can look wrong on a very recent GNOME). Log out and back in to see the result. Your previous settings are saved: you can undo from the menu.

<details>
<summary><b>Show the 12 extensions</b></summary>

| Extension | What it does |
|---|---|
| [Dash to Dock](https://extensions.gnome.org/extension/307/dash-to-dock/) | Dock at the bottom that hides when not used |
| [Burn My Windows](https://extensions.gnome.org/extension/4679/burn-my-windows/) | Animated effects when windows open and close |
| [Transparent Window Moving](https://extensions.gnome.org/extension/1446/transparent-window-moving/) | Windows become transparent while you move them |
| [User Themes](https://extensions.gnome.org/extension/19/user-themes/) | Allows custom themes for the top bar and menus |
| [Vitals](https://extensions.gnome.org/extension/1460/vitals/) | Temperatures in the top bar |
| [Caffeine](https://extensions.gnome.org/extension/517/caffeine/) | Button that stops the screen from turning off |
| [Clipboard History](https://extensions.gnome.org/extension/4839/clipboard-history/) | Keeps the last things you copied, passwords included |
| [Color Picker](https://extensions.gnome.org/extension/3396/color-picker/) | Reads the color of any point of the screen |
| [Applications Menu](https://extensions.gnome.org/extension/6/applications-menu/) | Menu with the applications by category |
| [Auto Move Windows](https://extensions.gnome.org/extension/16/auto-move-windows/) | Opens the apps you choose on a fixed workspace |
| [Launch New Instance](https://extensions.gnome.org/extension/600/launch-new-instance/) | A click on an icon always opens a new window |
| [Native Window Placement](https://extensions.gnome.org/extension/18/native-window-placement/) | More natural window layout in the overview |

</details>

## Recommended apps

Not in the menu, except `gh`: install them from their official websites.

- [**ferdium**](https://ferdium.org/): keeps all your chat and web apps in one window
- [**code**](https://code.visualstudio.com/): Visual Studio Code
- [**gh**](https://cli.github.com): GitHub from the terminal, sign in with `gh auth login`. Ubuntu 22.04 has an old version, here is [the latest one](https://github.com/cli/cli/blob/trunk/docs/install_linux.md)
- [**herdr**](https://github.com/herdrdev/herdr#install): keeps coding agents such as Claude Code running and shows which ones need an answer
- [**ArtCraft**](https://getartcraft.com/apps): open-source apps for documents, spreadsheets, presentations, PDF, images and video. Many are still at an early stage

## Documentation

- [Commands](docs/commands.md): use First Setup from the terminal
- [Change the lists](docs/customize.md): choose your own applications, extensions and settings
- [LaTeX](docs/latex.md): what to install, and a known problem
- [Docker with NVIDIA](docs/docker-nvidia.md): use the graphics card inside Docker
- [Tests](docs/tests.md): try everything without touching your computer (Docker must already be installed)

## License

[MIT](LICENSE). Extensions, themes and applications keep their own licenses.
