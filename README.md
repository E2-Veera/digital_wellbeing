<div align="center">

# 💧 Glow Reminder

### Cross-platform reminders to **drink water** and **rest your eyes** — starring an animated 3D avatar of *you* in a hacker/terminal popup. Runs on **macOS, Windows, and Linux**.

<img src="assets/preview.png" alt="Glow Reminder preview" width="560">

<br>

![macOS](https://img.shields.io/badge/macOS-11%2B-000000?style=flat-square&logo=apple&logoColor=white)
![Windows](https://img.shields.io/badge/Windows-10%2B-0078D6?style=flat-square&logo=windows&logoColor=white)
![Linux](https://img.shields.io/badge/Linux-AppImage%20%7C%20deb-FCC624?style=flat-square&logo=linux&logoColor=black)
![Price](https://img.shields.io/badge/price-free-2ea44f?style=flat-square)

</div>

---

## ✨ What it does

Your own **animated 3D avatar** walks onto the screen, does an action (drinks water / rests
his eyes), and a **neon-green terminal card** fades in with your message — then it quietly
fades away. Two independent reminders, living in your menu bar / system tray.

- 🧑‍💻 **Terminal / "developer" look** — dark card, window dots, `>` prompt, blinking cursor.
- 🎬 **Your avatar, animated** — walks in, drinks/rests, and thumbs-up.
- ⏱️ **Message syncs to the action** — the card appears right when he drinks, holds a few
  seconds, then auto-dismisses (click anywhere to close early).
- 💧👀 **Two reminders** — water (enters from the right) and 20/20/20 eye rest (from the
  left), each with its own avatar, interval, and message.
- 🖥️ **One app, three OSes** — macOS, Windows, and Linux.

---

## ⬇️ Download & Install

| OS | Download | After downloading |
|---|---|---|
| 🍎 **macOS** | [**Glow-Reminder-mac.dmg**](https://github.com/E2-Veera/digital_wellbeing/releases/latest/download/Glow-Reminder-mac.dmg) | Open → drag to **Applications** → run the `xattr` command below |
| 🪟 **Windows** | [**Glow-Reminder-windows.exe**](https://github.com/E2-Veera/digital_wellbeing/releases/latest/download/Glow-Reminder-windows.exe) | Run the installer → **More info → Run anyway** |
| 🐧 **Ubuntu / Linux** | [**.AppImage**](https://github.com/E2-Veera/digital_wellbeing/releases/latest/download/Glow-Reminder-linux.AppImage) · [**.deb**](https://github.com/E2-Veera/digital_wellbeing/releases/latest/download/Glow-Reminder-linux.deb) | `chmod +x *.AppImage` & run, or `sudo dpkg -i *.deb` |

<sub>Links point to the latest release. If one 404s, the installers are still being built by CI (see the note under the per-OS steps).</sub>

Per-OS details:

### 🍎 macOS — `.dmg`
1. Open the `.dmg`, drag **Glow Reminder** into **Applications**.
2. First launch (unsigned free app): open **Terminal** and run
   `/usr/bin/xattr -cr "/Applications/Glow Reminder.app"` — or **System Settings → Privacy &
   Security → Open Anyway**.

### 🪟 Windows — `.exe`
1. Run **`Glow Reminder Setup x.y.z.exe`** and follow the installer.
2. Windows SmartScreen may warn (unsigned app) → click **More info → Run anyway**.
3. It launches to the **system tray** (bottom-right, near the clock).

### 🐧 Linux — `.deb` (recommended) or `.AppImage`

**Ubuntu / Debian (incl. Ubuntu 24.04) — install the `.deb`:**
```bash
sudo apt install ./Glow-Reminder-linux.deb
```
> **Why not double-click it?** Ubuntu 24.04's **App Center only installs apps from its
> store — it can't install local `.deb` files**, so double-clicking says *"unknown
> source / can't install."* That's an Ubuntu limitation, not a problem with the app. The
> `apt install ./…` command above is the correct way (it also pulls in any dependencies).
> Prefer a click-to-install GUI? Install one first: `sudo apt install gdebi`, then
> right-click the `.deb` → **Open With → GDebi Package Installer** → Install.

**AppImage (no install needed, any distro):**
```bash
chmod +x Glow-Reminder-linux.AppImage
./Glow-Reminder-linux.AppImage
```
> Ubuntu 24.04 needs FUSE 2 for AppImages: `sudo apt install libfuse2t64` — or run it
> without FUSE: `./Glow-Reminder-linux.AppImage --appimage-extract-and-run`.

- The app runs with the sandbox disabled on Linux (required for Ubuntu 24.04's namespace
  restrictions) — it only ever shows local content, so this is safe.
- Tray icon missing on GNOME? `sudo apt install gir1.2-appindicator3-0.1` (or add the
  *AppIndicator* GNOME extension).

> **No installers in Releases yet?** They're produced by the **Build desktop apps** GitHub
> Action (`.github/workflows/build-desktop.yml`) — run it from the **Actions** tab, or push
> a `v*` tag, and it builds macOS/Windows/Linux installers and attaches them to the release.
> Or build it yourself below.

---

## 🛠️ Run / build from source (any OS)

Needs **Node.js 18+**.

```bash
cd electron
npm install
npm start                 # run it
```

Build an installer for the OS you're on:

```bash
npm run dist:mac          # → .dmg      (on macOS)
npm run dist:win          # → .exe      (on Windows)
npm run dist:linux        # → .AppImage + .deb  (on Linux)
```

---

## 🕹️ Using it

Click the **`</>` tray icon** (menu bar on macOS, system tray on Windows/Linux):

<img src="assets/menu_preview.png" alt="Glow Reminder menu" width="240">

| Item | Does |
|---|---|
| 💧 **Drink water now** | Show the water reminder right now |
| 👁 **Eye break now** | Show the 20/20/20 eye reminder |
| ⏸ **Pause / Resume** | Stop or restart the reminders |
| ⚙️ **Settings** | Intervals, messages, hold time, sound, flip avatar |
| 🖼 **Avatars ▸** | Set your water / eye avatar |
| ⏻ **Quit** | Exit |

**Defaults:** water every **45 min**, eyes every **20 min** (20-second rest), each held on
screen for **5 s** after the animation. Change any of it in **Settings**.

---

## 🎬 Make it *you* — your own avatar

Two avatars: **water** (walks in from the **right**) and **eye** (walks in from the
**left**). Set each from the tray menu → **Avatars ▸ Set Water Avatar…** / **Set Eye
Avatar…** → pick a **transparent GIF** of your animation.

### Generate your avatar with AI

Use an image-to-video tool (Google **Gemini / Veo**, Sora, Runway, Kling…). Upload a **photo
of yourself** and paste one of the prompts below. Ask for a **transparent background**, and
end the action on a **thumbs-up**. Then export it as a transparent GIF and set it from the
**Avatars** menu.

**💧 Water avatar** — *walks in from the right, drinks, thumbs-up* (made in Gemini):

> An animated 3D avatar walks in from the right side of the frame. He is an exact match to
> the provided reference image, maintaining the same facial features, hairstyle, skin tone,
> glasses, clothing, proportions, and overall appearance throughout the animation. The
> background remains completely transparent. As he comes to a natural stop, he raises the
> large Stanley tumbler he is holding with his right hand and brings it to his mouth. Ensure
> the tumbler remains in his hand until it reaches his lips. He takes a realistic sip,
> briefly tilts the tumbler as if drinking, and then lowers it back to a relaxed position at
> his side. After finishing the drink, he looks directly toward the viewer, smiles
> naturally, and gives a confident thumbs-up gesture with his left hand while continuing to
> hold the tumbler in his right hand. Keep all movements smooth, physically accurate, and
> naturally timed, ensuring the tumbler stays consistently aligned with his hand throughout
> the animation. Maintain the exact face, glasses, clothing, and overall appearance from the
> reference image for the entire video.

**👀 Eye avatar** — *walks in from the left, cleans glasses, thumbs-up*:

> An animated 3D avatar walks in from the left side of the frame. He is an exact match to the
> provided reference image, maintaining the same facial features, hairstyle, skin tone,
> glasses, clothing, proportions, and overall appearance throughout the animation. The
> background remains completely transparent. As he comes to a natural stop, he reaches into
> his right pants pocket with his right hand and pulls out a folded cleaning tissue. He then
> transfers his attention to his glasses. Using his left hand, he reaches up and firmly grips
> the glasses by the frame, ensuring the glasses remain properly positioned on his face until
> the moment his hand makes contact with them. He gently removes the glasses from his face
> and holds them securely in his left hand. With his right hand, he unfolds the tissue and
> carefully wipes both lenses and the frame using realistic cleaning motions, rotating the
> glasses slightly to clean each side. Once finished, he brings the glasses back to his face
> and uses both hands to accurately position and adjust them so they sit naturally and evenly.
> After confirming the glasses are properly in place, he crumples the used tissue, tosses it
> naturally off-screen, and then looks directly toward the viewer with a friendly smile.
> Finally, he gives a confident thumbs-up gesture with his right hand. Keep all movements
> smooth, physically accurate, and naturally timed, ensuring the glasses remain aligned with
> his hands during removal and replacement, and that they never disappear, float, or detach
> unrealistically. Maintain the exact face, glasses, clothing, and overall appearance from
> the reference image for the entire animation.

> **Tip:** keep the direction right for water and left for eye, always end on a thumbs-up,
> and make sure the background is transparent for the cleanest look.

---

<sub>A native macOS (Swift/AppKit) build also lives in this repo (`app/`, `build.sh`) — the
cross-platform Electron app in `electron/` is the recommended one for all three OSes.</sub>

<div align="center">

Stay hydrated &amp; keep glowing ✨

</div>
