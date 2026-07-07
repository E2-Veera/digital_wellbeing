<div align="center">

# Glow Reminder

### A tiny macOS menu-bar app that reminds you to **drink water** and **rest your eyes** — starring an animated pixel-you in a hacker/terminal popup.

<img src="assets/preview.png" alt="Glow Reminder preview" width="560">

<br>

<a href="https://github.com/E2-Veera/digital_wellbeing/raw/main/dist/Glow-Reminder.dmg">
  <img src="https://img.shields.io/badge/Download-Glow%20Reminder.dmg-2ea44f?style=for-the-badge&logo=apple&logoColor=white" alt="Download DMG">
</a>

<br><br>

![Platform](https://img.shields.io/badge/macOS-12%2B-000000?style=flat-square&logo=apple&logoColor=white)
![Swift](https://img.shields.io/badge/Swift-5-F05138?style=flat-square&logo=swift&logoColor=white)
![AppKit](https://img.shields.io/badge/AppKit-native-blue?style=flat-square)
![Size](https://img.shields.io/badge/download-~24MB-informational?style=flat-square)

</div>

---

## ✨ What it does

Your own **animated 3D avatar** walks onto the screen, does an action (drinks water / rests
his eyes), and a **neon-green terminal card** fades in with your message — then it quietly
fades away. Two independent reminders, fully configurable, living in the menu bar.

- 🧑‍💻 **Terminal / "developer" aesthetic** — dark card, window dots, `>` prompt, blinking
  cursor, SF Mono, soft neon glow.
- 🎬 **Your avatar, transparent & animated** — drop in a video and it's background-removed,
  centered, and stabilised automatically.
- ⏱️ **Message syncs to the action** — the card appears exactly when he drinks; then holds
  for a few seconds and auto-dismisses (no buttons to click).
- 💧👀 **Two reminders** — water (right side of screen) and 20/20/20 eye rest (left side),
  each with its own avatar, interval, and message.
- 🪶 **Menu-bar only** — no dock clutter, native AppKit, zero dependencies.

---

## ⬇️ Install

**Option 1 — Download the app (easiest)**

1. Grab **[Glow-Reminder.dmg](https://github.com/E2-Veera/digital_wellbeing/raw/main/dist/Glow-Reminder.dmg)** and open it.
2. Drag **Glow Reminder** into **Applications**.
3. **Clear the Gatekeeper flag** (one time). Open **Terminal** and run:
   ```bash
   xattr -cr "/Applications/Glow Reminder.app"
   ```
   Then open the app normally — look for the **`</>` icon** in your menu bar.

> #### ⚠️ "…is damaged / can't verify malware / move to Bin"?
> That's expected, and the app is **not** malware. macOS shows this for any app that
> isn't **notarized by Apple** — which requires a paid Apple Developer account ($99/yr)
> this hobby project doesn't have. The download is tagged "quarantined," and Gatekeeper
> blocks it. The `xattr -cr` command above removes that quarantine tag so it opens.
> Don't trust a random command? **Build it yourself** from source (Option 2) — it's all
> here, ~900 lines of Swift.

**Option 2 — Build from source**

```bash
git clone <this-repo> && cd glow-reminder
./build.sh                     # compiles + bundles "Glow Reminder.app"
open "build/Glow Reminder.app"
```
Needs Xcode command-line tools (`xcode-select --install`). No Xcode GUI required.
Package your own installer any time with `./make_dmg.sh` → `dist/Glow-Reminder.dmg`.

---

## 🕹️ Usage

Click the **`</>` menu-bar icon**:

| Item | Does |
|---|---|
| 💧 **Drink water now** | Preview the water reminder |
| 👁 **Eye break now** | Preview the 20/20/20 eye reminder |
| ⏸ **Pause / Resume** | Stop or restart the timers |
| ⚙️ **Settings** | Intervals, messages, hold time, sound, flip |
| 🖼 **Avatars ▸** | Set the water / eye avatar, open the folder |
| ⏻ **Quit** | Exit |

**Defaults:** water every **45 min**, eyes every **20 min** (20-second rest), each held on
screen for **5 s** after the animation. All configurable in **Settings**.

---

## 🎬 Two avatars — one per reminder

There are two slots, **water** and **eye**. Each plays its own animation. The water avatar
enters from the **right**; the eye avatar enters from the **left** (fixed layout).

### From a video (recommended)

MP4/MOV can't store transparency, so exporters bake a **checkerboard** into the pixels.
`make_avatar.sh` handles all of it — removes the checkerboard (even the pocket *between the
legs*), keeps solid props like a water bottle, centers & stabilises the character, and
detects the action moment so the message appears right then:

```bash
./make_avatar.sh water assets/drink_water_animation.mp4
./make_avatar.sh eye   assets/eye_break_animation.mp4
./build.sh
```

### Or a ready transparent GIF/PNG

Menu → **Avatars ▸ Set Water Avatar…** / **Set Eye Avatar…** → pick a transparent file.
Avatars live in `~/Library/Application Support/GlowReminder/` (`frames_water/`,
`frames_eye/`) — so **you and a friend never collide**; each person's avatars are local.

> **Share it:** send someone the `.dmg`; they set their own avatars from the menu. Or send
> the project and they run `make_avatar.sh` on their two clips.

---

## 🧠 How it works (the fun parts)

- **Background keying** (`tools/key_frames.py`, NumPy + SciPy): samples the real background
  brightness from the border, then removes any region — border-connected *or* enclosed —
  that matches it, while keeping bright interior objects (bottle, logo). Defringes and
  feathers the edges so there's no halo or jaggies.
- **Motion-preserving stabilisation:** a fixed viewport centered on the character's settled
  position keeps his real walk-in while planting his feet — no drift, no jitter.
- **Action detection:** a per-frame "cup-to-mouth" signal finds when he drinks, so the
  message reveal is timed to the animation (falls back to "arrival" for non-drink clips).
- **Frame extraction** (`tools/extract_frames.swift`, AVFoundation): pulls PNG frames from
  any video — no `ffmpeg` needed.
- **The app** (`app/main.swift`, ~900 lines of AppKit): a borderless floating `NSPanel`,
  custom-drawn terminal card + pill buttons, per-slot avatar cache, play-once frame player.

---

## 📁 Project structure

```
app/main.swift               # the whole app (Swift / AppKit)
build.sh                     # compile + bundle Glow Reminder.app
make_dmg.sh                  # package the app into dist/Glow-Reminder.dmg
make_avatar.sh               # video → transparent avatar for a slot (water|eye)
tools/extract_frames.swift   # AVFoundation frame extractor
tools/key_frames.py          # background removal + stabilise + action detection
tools/make_icon.py           # builds the menu-bar + app icons
Resources/avatar_water/      # water avatar frames  (+ fps.txt, reveal.txt)
Resources/avatar_eye/        # eye avatar frames
assets/                      # source videos, icons, preview
dist/Glow-Reminder.dmg       # the downloadable installer (after ./make_dmg.sh)
```

---

<div align="center">

Stay hydrated &amp; keep glowing ✨

</div>
