<div align="center">

# Glow Reminder

### A tiny macOS menu-bar app that reminds you to **drink water** and **rest your eyes** — starring an animated 3D avatar of *you* in a hacker/terminal popup.

<img src="assets/preview.png" alt="Glow Reminder preview" width="560">

<br>

<a href="https://github.com/E2-Veera/digital_wellbeing/releases/latest/download/Glow-Reminder.dmg">
  <img src="https://img.shields.io/badge/Download-Glow%20Reminder.dmg-2ea44f?style=for-the-badge&logo=apple&logoColor=white" alt="Download DMG">
</a>

<br><br>

![Platform](https://img.shields.io/badge/macOS-12%2B-000000?style=flat-square&logo=apple&logoColor=white)
![Price](https://img.shields.io/badge/price-free-2ea44f?style=flat-square)
![Size](https://img.shields.io/badge/download-~24MB-informational?style=flat-square)

</div>

---

## ✨ What it does

Your own **animated 3D avatar** walks onto the screen, does an action (drinks water / rests
his eyes), and a **neon-green terminal card** fades in with your message — then it quietly
fades away. Two independent reminders, living in the menu bar.

- 🧑‍💻 **Terminal / "developer" look** — dark card, window dots, `>` prompt, blinking cursor,
  neon-green monospace text.
- 🎬 **Your avatar, animated** — a little 3D you that walks in, drinks/rests, and thumbs-up.
- ⏱️ **Message syncs to the action** — the card appears right when he drinks, holds a few
  seconds, then auto-dismisses (no buttons to click).
- 💧👀 **Two reminders** — water (enters from the right) and 20/20/20 eye rest (from the
  left), each with its own avatar, interval, and message.
- 🪶 **Menu-bar only** — no dock clutter, quietly runs in the background.

---

## ⬇️ Install

1. **[Download Glow-Reminder.dmg](https://github.com/E2-Veera/digital_wellbeing/releases/latest/download/Glow-Reminder.dmg)** and open it.
2. Drag **Glow Reminder** into **Applications**.
3. **Clear the Gatekeeper flag** (one time). Open **Terminal** and paste:
   ```bash
   /usr/bin/xattr -cr "/Applications/Glow Reminder.app"
   ```
4. Open the app — look for the **`</>` icon** in your menu bar.

> #### ⚠️ Seeing "…is damaged / can't verify malware / move to Bin"?
> That's expected, and the app is **not** malware. macOS shows this for any free app that
> isn't notarized by Apple (that needs a paid Apple Developer account). The command in
> step 3 removes the "quarantine" tag macOS puts on downloads, so it opens normally — you
> only do it once. *(Use the full path `/usr/bin/xattr` so it works even if another `xattr`
> is on your `PATH`.)*
>
> **Prefer no Terminal?** After the "Not Opened" dialog, open **System Settings → Privacy &
> Security**, scroll down, and click **Open Anyway** for Glow Reminder.

---

## 🕹️ Using it

Click the **`</>` menu-bar icon**:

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

There are two avatars: **water** (walks in from the **right**) and **eye** (walks in from the
**left**). Set each one from the menu → **Avatars ▸ Set Water Avatar…** / **Set Eye Avatar…**
→ pick a **transparent GIF** of your animation.

### Generate your avatar with AI

Use an image-to-video tool (Google **Gemini / Veo**, Sora, Runway, Kling…). Upload a **photo
of yourself** and paste one of the prompts below. Ask for a **transparent background**, and
end the action on a **thumbs-up** (the app freezes on the last frame). Then export it as a
transparent GIF and set it from the **Avatars** menu.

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

> An animated 3D avatar walks in from the left side of the frame. He is an exact match to
> the provided reference image, maintaining the same facial features, hairstyle, skin tone,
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

<div align="center">

Stay hydrated &amp; keep glowing ✨

</div>
