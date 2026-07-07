# 💧 Glow Reminder

A tiny **macOS menu-bar app** that reminds you to **drink water** and **rest your eyes
(20/20/20 rule)** — showing your own **animated avatar** and a **custom message**, just
like the reel that inspired it.

- Lives in the menu bar (the 💧 icon), no dock clutter.
- Floating popup with your animated GIF + message + **Yes / Snooze** buttons.
- Two independent reminders (water + eyes), each with its own interval & message.
- Swap the avatar with one click — great for sharing with a friend/colleague.

---

## Run it

Double-click **`build/Glow Reminder.app`**, or:

```bash
open "build/Glow Reminder.app"
```

Look for the **💧 drop icon in your menu bar** (top-right). Click it for the menu.

> First launch on another Mac: because the app isn't notarized by Apple, macOS may say
> *"cannot be opened."* Fix: **right-click the app → Open → Open**, once. After that it
> launches normally. (Or: System Settings → Privacy & Security → "Open Anyway".)

### Build from source
```bash
./build.sh
```
Needs the Xcode command-line tools (`xcode-select --install`). No Xcode GUI required.

---

## Use it

Click the **💧 menu-bar icon**:

| Menu item | What it does |
|---|---|
| **Drink water now** | Fire the water popup immediately (test it) |
| **Eye break now** | Fire the 20/20/20 popup with a rest countdown |
| **Pause / Resume reminders** | Stop or restart the timers |
| **Settings…** | Set intervals, messages, snooze, sound |
| **Change Avatar…** | Pick your own GIF/image |
| **Open Avatar Folder** | Reveal where the avatar file lives |
| **Quit** | Exit |

Defaults: water every **45 min**, eyes every **20 min** (20-second rest). Each reminder
plays the avatar **once** (walks in → drinks → thumbs-up); the terminal message **appears
when he drinks**, then the final frame + message **hold for 5 s** (set **Hold on screen**
in Settings) before it fades out. No buttons — it auto-dismisses, or click it to close now.
The message uses a **neon-green terminal** theme. If your avatar walks the wrong way,
toggle **Flip avatar left ↔ right** in Settings.

---

## 🖼 Two avatars — one per reminder

There are **two independent avatar slots**: **water** and **eye**. Each reminder plays its
own animation, so you can have him drinking for water and doing something else for the eye
break. Each avatar floats freely (no box) and plays a **transparent frame animation**.

### A) From a video (recommended — handles the "checkerboard" problem)
MP4/MOV can't store transparency, so exporters bake the transparency **checkerboard into
the pixels**. `make_avatar.sh` fixes that automatically (removes the checkerboard or solid
background, centres & stabilises the character, softens edges, and detects when the
"action" happens so the message appears then). **Pass the slot** as the first argument:

```bash
./make_avatar.sh water assets/drink_water_animation.mp4   # the water reminder
./make_avatar.sh eye   assets/eye_rest_animation.mp4       # the eye reminder
./build.sh                                                 # bake into the shareable app
```
(optional 3rd arg = max height in px). Then quit & reopen the app (or trigger that
reminder) to see it.

> The water avatar was made from `assets/drink_water_animation.mp4` this way. The eye slot
> currently reuses the water clip as a placeholder — drop in an eye-rest video and run
> `./make_avatar.sh eye <video>` to replace it.

### B) A ready transparent GIF/PNG (no rebuild)
Menu → **Avatars ▸ Set Water Avatar…** or **Set Eye Avatar…** → pick a **transparent**
GIF/PNG for that slot. Files live in `~/Library/Application Support/GlowReminder/`
(`frames_water/`, `frames_eye/`).

### Sharing with your colleague
Two options:
- **Send the app:** zip `build/Glow Reminder.app`. They open it and use **Avatars ▸ Set … Avatar…**
  with their own transparent GIFs. Your avatars and theirs never collide — each person's
  avatars live in their own Application Support folder.
- **Send the project:** they drop their clips in `assets/`, run
  `./make_avatar.sh water <clip> && ./make_avatar.sh eye <clip> && ./build.sh`.

---

## 🎨 Making the avatar look great

- **Best input:** a short clip of a 3D/chibi character (like yours) on a plain or
  checkerboard background. The tool keys it out for you — no manual background removal.
- If you only have a photo, make a chibi/3D version first (Picrew, an AI image tool, etc.),
  record/export a few seconds of it moving, then run `make_avatar.sh`.
- Keep the character **fully inside the frame** in the part you want to loop (the tool
  auto-trims frames where it walks off the edges).
- Output frames are capped at ~460 px tall and shown ~240 px in the popup.

---

## Where things live
```
app/main.swift               # the whole app (Swift / AppKit)
build.sh                     # compiles + bundles "Glow Reminder.app"
make_avatar.sh               # video → transparent avatar frames (background removal)
tools/extract_frames.swift   # pulls frames from a video (AVFoundation)
tools/key_frames.py          # removes checkerboard/solid bg, centres, feathers edges
make_placeholder_avatar.py   # generates the starter placeholder avatar
Resources/avatar_frames/     # the active avatar's transparent PNG frames
Resources/avatar.gif         # single-file fallback avatar
assets/                      # put your source video here
build/Glow Reminder.app      # the built app (after ./build.sh)
```

Stay hydrated & keep glowing ✨
