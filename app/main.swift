import Cocoa

// =============================================================================
// Glow Reminder — a menu-bar app that reminds you to drink water and rest your
// eyes (20/20/20 rule), showing your own animated avatar + a custom message.
//
// Everything is configurable in the Settings window. The avatar is just a file
// you swap via "Change Avatar…" — no code changes needed.
// =============================================================================

// MARK: - Avatar slots

/// The two reminders each have their own avatar animation.
enum AvatarSlot: String, CaseIterable {
    case water, eye
    var folder: String { "frames_\(rawValue)" }       // Application Support
    var gifName: String { "avatar_\(rawValue).gif" }   // single-file fallback
    var bundleFolder: String { "avatar_\(rawValue)" }  // bundled default frames
    var title: String { self == .water ? "Water" : "Eye" }
    /// Fixed screen side: water enters from the right, eye from the left.
    var onLeftSide: Bool { self == .eye }
}

// MARK: - Paths

enum Paths {
    static var supportDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory,
                                            in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("GlowReminder", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir,
                                                 withIntermediateDirectories: true)
        return dir
    }
    /// Legacy single-file fallback shared by both slots.
    static var avatarURL: URL { supportDir.appendingPathComponent("avatar.gif") }
    /// Per-slot frame folder (frame_0000.png…, fps.txt, reveal.txt).
    static func framesDir(_ slot: AvatarSlot) -> URL {
        supportDir.appendingPathComponent(slot.folder, isDirectory: true)
    }
    /// Per-slot single-file (GIF/PNG) fallback.
    static func gifURL(_ slot: AvatarSlot) -> URL {
        supportDir.appendingPathComponent(slot.gifName)
    }
}

// MARK: - Avatar source (frame sequence preferred, GIF/image fallback)

/// One loaded avatar: frame sequence (preferred) or a single GIF/image.
struct LoadedAvatar {
    var frames: [NSImage] = []
    var fps: Double = 15
    var revealFrame: Int = 0
    var single: NSImage?

    var revealDelay: Double { frames.count > 1 ? Double(revealFrame) / fps : 0 }
    var animDuration: Double { frames.count > 1 ? Double(frames.count) / fps : 0 }
    var aspect: CGFloat {
        let img = frames.first ?? single
        guard let s = img?.size, s.height > 0 else { return 0.5 }
        return s.width / s.height
    }
    var isEmpty: Bool { frames.isEmpty && single == nil }
}

/// Loads & caches an avatar per slot.
final class AvatarStore {
    static let shared = AvatarStore()
    private var cache: [AvatarSlot: LoadedAvatar] = [:]

    /// Drop the cache (call after changing avatars or the flip setting).
    func reload() { cache.removeAll() }

    func avatar(_ slot: AvatarSlot) -> LoadedAvatar {
        if let a = cache[slot] { return a }
        let a = load(slot)
        cache[slot] = a
        return a
    }

    private func load(_ slot: AvatarSlot) -> LoadedAvatar {
        var a = LoadedAvatar()
        let fm = FileManager.default
        let dir = Paths.framesDir(slot)
        if let files = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
            let pngs = files
                .filter { $0.lastPathComponent.hasPrefix("frame_") && $0.pathExtension.lowercased() == "png" }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
            a.frames = pngs.compactMap { NSImage(contentsOf: $0) }
        }
        if let s = try? String(contentsOf: dir.appendingPathComponent("fps.txt")),
           let v = Double(s.trimmingCharacters(in: .whitespacesAndNewlines)), v > 0 { a.fps = v }
        if let s = try? String(contentsOf: dir.appendingPathComponent("reveal.txt")),
           let v = Int(s.trimmingCharacters(in: .whitespacesAndNewlines)), v >= 0 { a.revealFrame = v }
        if a.frames.isEmpty {
            a.single = NSImage(contentsOf: Paths.gifURL(slot)) ?? NSImage(contentsOf: Paths.avatarURL)
        }
        // if a slot is empty, fall back to the water avatar so something shows
        if a.isEmpty && slot != .water { return load(.water) }

        if Settings.shared.flipAvatar {
            a.frames = a.frames.map(AvatarStore.flippedHorizontally)
            a.single = a.single.map(AvatarStore.flippedHorizontally)
        }
        return a
    }

    /// Returns a horizontally-mirrored copy of an image.
    static func flippedHorizontally(_ img: NSImage) -> NSImage {
        let size = img.size
        guard size.width > 0, size.height > 0 else { return img }
        let out = NSImage(size: size)
        out.lockFocus()
        let t = NSAffineTransform()
        t.translateX(by: size.width, yBy: 0)
        t.scaleX(by: -1, yBy: 1)
        t.concat()
        img.draw(at: .zero, from: NSRect(origin: .zero, size: size),
                 operation: .sourceOver, fraction: 1)
        out.unlockFocus()
        return out
    }
}

// MARK: - Animated avatar view

/// Plays the frame sequence with a timer, or animates a GIF natively.
final class AvatarView: NSImageView {
    private var frames: [NSImage] = []
    private var fps: Double = 15
    private var idx = 0
    private var timer: Timer?

    func configure(_ avatar: LoadedAvatar) {
        stop()
        imageScaling = .scaleProportionallyUpOrDown
        animates = true
        wantsLayer = true
        frames = avatar.frames
        fps = avatar.fps
        if let first = frames.first {
            image = first
            start()
        } else {
            image = avatar.single      // NSImageView animates GIFs itself
        }
    }

    private func start() {
        guard frames.count > 1 else { return }
        // Play through ONCE, then freeze on the last frame (the thumbs-up pose).
        let t = Timer(timeInterval: 1.0 / fps, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.idx + 1 < self.frames.count {
                self.idx += 1
                self.image = self.frames[self.idx]
            } else {
                self.timer?.invalidate()
                self.timer = nil       // hold on the final frame — no loop
            }
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    func stop() { timer?.invalidate(); timer = nil; idx = 0 }
    deinit { stop() }
}

// MARK: - Settings (persisted in UserDefaults)

final class Settings {
    static let shared = Settings()
    private let d = UserDefaults.standard

    private init() {
        let defaults: [String: Any] = [
            "waterEnabled": true,
            "waterIntervalMin": 45,
            "waterMessage": "Time to drink water to keep your skin glowing!",
            "waterButton": "Yes, I drank",
            "eyeEnabled": true,
            "eyeIntervalMin": 20,
            "eyeBreakSeconds": 20,
            "eyeMessage": "Look 20 feet away for 20 seconds — rest your eyes.",
            "eyeButton": "Done",
            "snoozeMin": 5,
            "playSound": true,
            "autoCloseSec": 5,
        ]
        for (k, v) in defaults where d.object(forKey: k) == nil {
            d.set(v, forKey: k)
        }
    }

    var waterEnabled: Bool { get { d.bool(forKey: "waterEnabled") } set { d.set(newValue, forKey: "waterEnabled") } }
    var waterIntervalMin: Int { get { max(1, d.integer(forKey: "waterIntervalMin")) } set { d.set(newValue, forKey: "waterIntervalMin") } }
    var waterMessage: String { get { d.string(forKey: "waterMessage") ?? "" } set { d.set(newValue, forKey: "waterMessage") } }
    var waterButton: String { get { d.string(forKey: "waterButton") ?? "OK" } set { d.set(newValue, forKey: "waterButton") } }

    var eyeEnabled: Bool { get { d.bool(forKey: "eyeEnabled") } set { d.set(newValue, forKey: "eyeEnabled") } }
    var eyeIntervalMin: Int { get { max(1, d.integer(forKey: "eyeIntervalMin")) } set { d.set(newValue, forKey: "eyeIntervalMin") } }
    var eyeBreakSeconds: Int { get { max(1, d.integer(forKey: "eyeBreakSeconds")) } set { d.set(newValue, forKey: "eyeBreakSeconds") } }
    var eyeMessage: String { get { d.string(forKey: "eyeMessage") ?? "" } set { d.set(newValue, forKey: "eyeMessage") } }
    var eyeButton: String { get { d.string(forKey: "eyeButton") ?? "Done" } set { d.set(newValue, forKey: "eyeButton") } }

    var snoozeMin: Int { get { max(1, d.integer(forKey: "snoozeMin")) } set { d.set(newValue, forKey: "snoozeMin") } }
    var playSound: Bool { get { d.bool(forKey: "playSound") } set { d.set(newValue, forKey: "playSound") } }
    /// Seconds to hold the final (thumbs-up) frame + message before dismissing.
    var autoCloseSec: Int { get { max(0, d.integer(forKey: "autoCloseSec")) } set { d.set(newValue, forKey: "autoCloseSec") } }
    /// Mirror the avatar horizontally (flip walk direction).
    var flipAvatar: Bool { get { d.bool(forKey: "flipAvatar") } set { d.set(newValue, forKey: "flipAvatar") } }
}

// MARK: - Theme

enum Theme {
    /// Neon green accent (softened — not fully bright).
    static let accent = NSColor(srgbRed: 0.20, green: 0.78, blue: 0.40, alpha: 1)
    static let neutralButton = NSColor(srgbRed: 0.30, green: 0.32, blue: 0.38, alpha: 1)
    // terminal / "developer" palette
    static let cardBG = NSColor(srgbRed: 0.043, green: 0.055, blue: 0.086, alpha: 0.97)
    static let cardBorder = NSColor(srgbRed: 0.20, green: 0.78, blue: 0.40, alpha: 0.30)
    static let dimText = NSColor(srgbRed: 0.55, green: 0.60, blue: 0.64, alpha: 1)
    static let white = NSColor(srgbRed: 0.90, green: 0.92, blue: 0.94, alpha: 1)
    /// Monospace coding font (SF Mono on modern macOS).
    static func code(_ size: CGFloat, _ weight: NSFont.Weight = .medium) -> NSFont {
        NSFont.monospacedSystemFont(ofSize: size, weight: weight)
    }
}

// MARK: - Custom filled "pill" button (reliable colour in any appearance)

/// A borderless, layer-drawn rounded button. Unlike a standard button with
/// `bezelColor`, this always paints the exact fill — the system never overrides
/// it with the default-button blue.
final class PillButton: NSButton {
    private let fill: NSColor       // fill (filled) or border+text (outline)
    private let fg: NSColor         // text colour when filled
    private let filled: Bool
    private let titleFont: NSFont

    init(title: String, fill: NSColor, fg: NSColor, filled: Bool = true,
         font: NSFont? = nil, target: AnyObject?, action: Selector?) {
        self.fill = fill; self.fg = fg; self.filled = filled
        self.titleFont = font ?? Theme.code(12, .bold)
        super.init(frame: .zero)
        self.title = title
        self.target = target
        self.action = action
        self.isBordered = false
        self.bezelStyle = .regularSquare
        self.setButtonType(.momentaryChange)
        self.wantsLayer = true
        self.focusRingType = .none
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var intrinsicContentSize: NSSize {
        let s = (title as NSString).size(withAttributes: [.font: titleFont])
        return NSSize(width: ceil(s.width) + 30, height: 34)
    }

    override func draw(_ dirtyRect: NSRect) {
        let inset = bounds.insetBy(dx: 1, dy: 1)
        let path = NSBezierPath(roundedRect: inset, xRadius: 8, yRadius: 8)
        let textColor: NSColor
        if filled {
            let c = isHighlighted ? (fill.blended(withFraction: 0.18, of: .black) ?? fill) : fill
            c.setFill(); path.fill()
            textColor = fg
        } else {
            (isHighlighted ? fill.withAlphaComponent(0.15) : Theme.cardBG).setFill()
            path.fill()
            fill.setStroke(); path.lineWidth = 1.5; path.stroke()
            textColor = fill
        }
        let para = NSMutableParagraphStyle(); para.alignment = .center
        let str = NSAttributedString(string: title, attributes: [
            .font: titleFont, .foregroundColor: textColor, .paragraphStyle: para])
        let h = str.size().height
        str.draw(in: NSRect(x: 0, y: (bounds.height - h) / 2 - 1, width: bounds.width, height: h))
    }
}

// MARK: - Terminal-style message card

/// A dark "code editor / terminal" card: window dots, a filename, and a `>`
/// prompt with neon-green monospace text and a blinking cursor.
final class TerminalCard: NSView {
    private let base: String
    private let msgLabel = NSTextField(wrappingLabelWithString: "")
    private var blink = true
    /// Optional second line for the eye-break countdown (nil for water).
    private(set) var countdown: NSTextField?

    init(message: String, filename: String, countdownSeconds: Int? = nil) {
        self.base = message
        super.init(frame: .zero)
        wantsLayer = true
        layer?.backgroundColor = Theme.cardBG.cgColor
        layer?.cornerRadius = 10
        layer?.borderWidth = 1
        layer?.borderColor = Theme.cardBorder.cgColor
        // soft neon glow
        layer?.shadowColor = Theme.accent.cgColor
        layer?.shadowRadius = 7
        layer?.shadowOpacity = 0.25
        layer?.shadowOffset = .zero
        layer?.masksToBounds = false

        func dot(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSView {
            let v = NSView(); v.wantsLayer = true
            v.layer?.backgroundColor = NSColor(srgbRed: r, green: g, blue: b, alpha: 1).cgColor
            v.layer?.cornerRadius = 5
            v.translatesAutoresizingMaskIntoConstraints = false
            v.widthAnchor.constraint(equalToConstant: 10).isActive = true
            v.heightAnchor.constraint(equalToConstant: 10).isActive = true
            return v
        }
        let dots = NSStackView(views: [dot(1, 0.37, 0.34), dot(1, 0.74, 0.18),
                                       dot(0.15, 0.79, 0.25)])
        dots.spacing = 7
        let file = NSTextField(labelWithString: filename)
        file.font = Theme.code(10.5); file.textColor = Theme.dimText
        let header = NSStackView(views: [dots, file])
        header.spacing = 12; header.alignment = .centerY

        msgLabel.isSelectable = false
        msgLabel.maximumNumberOfLines = 5
        msgLabel.translatesAutoresizingMaskIntoConstraints = false
        msgLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 300).isActive = true
        render()

        var rows: [NSView] = [header, msgLabel]
        if let secs = countdownSeconds {
            let c = NSTextField(labelWithString: "// resting — \(secs)s")
            c.font = Theme.code(11.5, .medium)
            c.textColor = Theme.dimText
            countdown = c
            rows.append(c)
        }

        let stack = NSStackView(views: rows)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 11
        stack.edgeInsets = NSEdgeInsets(top: 22, left: 17, bottom: 17, right: 17)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func render() {
        let s = NSMutableAttributedString()
        s.append(NSAttributedString(string: "> ", attributes: [
            .font: Theme.code(13, .bold), .foregroundColor: Theme.dimText]))
        s.append(NSAttributedString(string: base, attributes: [
            .font: Theme.code(13, .medium), .foregroundColor: Theme.accent]))
        s.append(NSAttributedString(string: blink ? " ▋" : "  ", attributes: [
            .font: Theme.code(13, .bold), .foregroundColor: Theme.accent]))
        msgLabel.attributedStringValue = s
    }

    func tickCursor() { blink.toggle(); render() }
}

// MARK: - Click-anywhere-to-dismiss container

/// Any click inside the popup dismisses it (there are no buttons — auto-dismiss
/// or a click closes it). hitTest funnels all clicks to self.
final class ClickThroughView: NSView {
    var onClick: (() -> Void)?
    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        return bounds.contains(local) ? self : nil
    }
    override func mouseDown(with event: NSEvent) { onClick?() }
}

// MARK: - Reminder popup window

/// A floating, non-activating, frameless panel: the avatar floats freely on the
/// screen while the instruction shows in a terminal-style card with neon-green
/// monospace text — a "developer" look. Blends over whatever is behind it.
final class ReminderPopup {
    private var panel: NSPanel?
    private var avatarView: AvatarView?
    private var countdownTimer: Timer?
    private var autoCloseTimer: Timer?
    private var blinkTimer: Timer?
    private var revealTimer: Timer?
    private var terminalCard: TerminalCard?
    private var countdownLabel: NSTextField?
    private var secondsLeft = 0
    private var onSnooze: (() -> Void)?

    func show(slot: AvatarSlot,
              message: String,
              buttonTitle: String,
              countdownSeconds: Int?,
              playSound: Bool,
              holdSeconds: Int,
              onSnooze: @escaping () -> Void) {
        close() // never stack two popups
        self.onSnooze = onSnooze

        let loaded = AvatarStore.shared.avatar(slot)

        // --- avatar (floats free, no background) ---
        let avatar = AvatarView()
        avatar.configure(loaded)
        avatar.translatesAutoresizingMaskIntoConstraints = true
        let avatarH: CGFloat = 240
        let aspect = max(0.2, min(1.6, loaded.aspect))
        let aw = (avatarH * aspect).rounded()
        self.avatarView = avatar

        // --- message: terminal-style card (countdown lives inside it) ---
        if let secs = countdownSeconds { secondsLeft = secs }
        let filename = countdownSeconds == nil ? "hydrate.sh" : "eyes.sh"
        let card = TerminalCard(message: message, filename: filename,
                                countdownSeconds: countdownSeconds)
        card.translatesAutoresizingMaskIntoConstraints = true
        self.terminalCard = card
        self.countdownLabel = card.countdown

        // --- overlap layout: terminal sits on the avatar's TOP-LEFT ---
        // `margin` keeps the card's neon glow from being clipped by the window
        // edge and gives the whole popup breathing room.
        let cardSize = card.fittingSize
        let overlapX = min(34, aw * 0.20)          // gentle overlap onto the avatar
        let margin: CGFloat = 18
        let contentW = cardSize.width + aw - overlapX
        let contentH = avatarH
        let rootW = contentW + margin * 2
        let rootH = contentH + margin * 2
        let cardTopY = margin + contentH - cardSize.height
        if slot.onLeftSide {
            // eye: avatar bottom-LEFT, card top-RIGHT (mirror)
            avatar.frame = NSRect(x: margin, y: margin, width: aw, height: avatarH)
            card.frame = NSRect(x: margin + contentW - cardSize.width, y: cardTopY,
                                width: cardSize.width, height: cardSize.height)
        } else {
            // water: avatar bottom-RIGHT, card top-LEFT
            avatar.frame = NSRect(x: margin + contentW - aw, y: margin,
                                  width: aw, height: avatarH)
            card.frame = NSRect(x: margin, y: cardTopY,
                                width: cardSize.width, height: cardSize.height)
        }

        let root = ClickThroughView()
        root.onClick = { [weak self] in self?.close() }
        root.frame = NSRect(x: 0, y: 0, width: rootW, height: rootH)
        root.addSubview(avatar)
        root.addSubview(card)         // card above avatar
        let size = NSSize(width: rootW, height: rootH)

        let p = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                        styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = .floating
        p.isFloatingPanel = true
        p.becomesKeyOnlyIfNeeded = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary,
                                .ignoresCycle]
        p.contentView = root

        // position: bottom-right of the active screen
        if let screen = NSScreen.main {
            let vf = screen.visibleFrame
            let edge: CGFloat = 28
            // water sits bottom-right; eye sits bottom-left (it walks in from the left)
            let x = slot.onLeftSide ? vf.minX + edge : vf.maxX - size.width - edge
            let y = vf.minY + edge
            p.setFrameOrigin(NSPoint(x: x, y: y))
        }

        // avatar starts animating immediately; the message card is hidden until
        // the character reaches the "drink" moment, then it fades in.
        card.alphaValue = 0
        p.alphaValue = 0
        p.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.25
            p.animator().alphaValue = 1
        }
        self.panel = p

        // reveal the message when he drinks (or right away if there's no walk-in)
        let revealContent: () -> Void = { [weak self] in
            guard let self = self, self.panel != nil else { return }
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.3
                card.animator().alphaValue = 1
            }
            if playSound { NSSound(named: "Glass")?.play() }
            let bt = Timer(timeInterval: 0.55, repeats: true) { [weak self] _ in
                self?.terminalCard?.tickCursor()
            }
            RunLoop.main.add(bt, forMode: .common)
            self.blinkTimer = bt
            if countdownSeconds != nil { self.startCountdown() }
        }

        let delay = loaded.revealDelay
        if delay > 0.05 {
            let rt = Timer(timeInterval: delay, repeats: false) { _ in revealContent() }
            RunLoop.main.add(rt, forMode: .common)
            revealTimer = rt
        } else {
            revealContent()
        }

        // Auto-dismiss: play the animation ONCE, then hold `holdSeconds` on the
        // final (thumbs-up) frame, then fade out. Eye breaks also wait out their
        // rest countdown.
        var dismissDelay = loaded.animDuration + Double(max(0, holdSeconds))
        if let cs = countdownSeconds {
            dismissDelay = max(dismissDelay, delay + Double(cs) + 2)
        }
        let dt = Timer(timeInterval: dismissDelay, repeats: false) { [weak self] _ in
            self?.fadeOutAndClose()
        }
        RunLoop.main.add(dt, forMode: .common)
        autoCloseTimer = dt
    }

    private func fadeOutAndClose() {
        guard let p = panel else { close(); return }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.3
            p.animator().alphaValue = 0
        }, completionHandler: { [weak self] in self?.close() })
    }

    private func startCountdown() {
        countdownTimer?.invalidate()
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.secondsLeft -= 1
            if self.secondsLeft <= 0 {
                self.countdownTimer?.invalidate()
                self.countdownLabel?.stringValue = "// done ✓"
                self.countdownLabel?.textColor = Theme.accent
                if Settings.shared.playSound { NSSound(named: "Glass")?.play() }
            } else {
                self.countdownLabel?.stringValue = "// resting — \(self.secondsLeft)s"
            }
        }
        RunLoop.main.add(t, forMode: .common)
        countdownTimer = t
    }

    @objc private func dismissTapped() { close() }

    @objc private func snoozeTapped() {
        let cb = onSnooze
        close()
        cb?()
    }

    func close() {
        countdownTimer?.invalidate()
        countdownTimer = nil
        autoCloseTimer?.invalidate()
        autoCloseTimer = nil
        blinkTimer?.invalidate()
        blinkTimer = nil
        revealTimer?.invalidate()
        revealTimer = nil
        terminalCard = nil
        countdownLabel = nil
        onSnooze = nil
        avatarView?.stop()
        avatarView = nil
        panel?.orderOut(nil)
        panel = nil
    }
}

// MARK: - Settings window

final class SettingsWindowController {
    private var window: NSWindow?

    // field references
    private var waterEnabled: NSButton!
    private var waterInterval: NSTextField!
    private var waterMessage: NSTextField!
    private var eyeEnabled: NSButton!
    private var eyeInterval: NSTextField!
    private var eyeBreak: NSTextField!
    private var eyeMessage: NSTextField!
    private var snooze: NSTextField!
    private var autoClose: NSTextField!
    private var soundEnabled: NSButton!
    private var flipAvatar: NSButton!

    var onSave: (() -> Void)?

    private func intField(_ value: Int, min: Int = 1, width: CGFloat = 60) -> NSTextField {
        let f = NSTextField(string: String(value))
        let fmt = NumberFormatter()
        fmt.minimum = NSNumber(value: min)
        fmt.maximum = 1440
        fmt.allowsFloats = false
        f.formatter = fmt
        f.alignment = .right
        f.translatesAutoresizingMaskIntoConstraints = false
        f.widthAnchor.constraint(equalToConstant: width).isActive = true
        return f
    }

    private func textField(_ value: String) -> NSTextField {
        let f = NSTextField(string: value)
        f.translatesAutoresizingMaskIntoConstraints = false
        f.widthAnchor.constraint(equalToConstant: 320).isActive = true
        return f
    }

    private func row(_ label: String, _ control: NSView) -> NSStackView {
        let l = NSTextField(labelWithString: label)
        l.alignment = .right
        l.translatesAutoresizingMaskIntoConstraints = false
        l.widthAnchor.constraint(equalToConstant: 130).isActive = true
        let s = NSStackView(views: [l, control])
        s.orientation = .horizontal
        s.alignment = .centerY
        s.spacing = 10
        return s
    }

    private func header(_ text: String) -> NSTextField {
        let l = NSTextField(labelWithString: text)
        l.font = .systemFont(ofSize: 13, weight: .bold)
        l.textColor = .secondaryLabelColor
        return l
    }

    func show() {
        if let w = window { w.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true); return }
        let s = Settings.shared

        waterEnabled = NSButton(checkboxWithTitle: "Enable water reminders", target: nil, action: nil)
        waterEnabled.state = s.waterEnabled ? .on : .off
        waterInterval = intField(s.waterIntervalMin)
        waterMessage = textField(s.waterMessage)

        eyeEnabled = NSButton(checkboxWithTitle: "Enable eye reminders (20/20/20)", target: nil, action: nil)
        eyeEnabled.state = s.eyeEnabled ? .on : .off
        eyeInterval = intField(s.eyeIntervalMin)
        eyeBreak = intField(s.eyeBreakSeconds)
        eyeMessage = textField(s.eyeMessage)

        snooze = intField(s.snoozeMin)
        autoClose = intField(s.autoCloseSec, min: 0)
        soundEnabled = NSButton(checkboxWithTitle: "Play a sound with each reminder", target: nil, action: nil)
        soundEnabled.state = s.playSound ? .on : .off
        flipAvatar = NSButton(checkboxWithTitle: "Flip avatar left ↔ right", target: nil, action: nil)
        flipAvatar.state = s.flipAvatar ? .on : .off

        let saveBtn = NSButton(title: "Save", target: self, action: #selector(saveTapped))
        saveBtn.bezelStyle = .rounded
        saveBtn.keyEquivalent = "\r"
        saveBtn.controlSize = .large

        let content = NSStackView(views: [
            header("💧  WATER"),
            waterEnabled,
            row("Every (minutes):", waterInterval),
            row("Message:", waterMessage),
            header("👀  EYES (20/20/20)"),
            eyeEnabled,
            row("Every (minutes):", eyeInterval),
            row("Rest for (seconds):", eyeBreak),
            row("Message:", eyeMessage),
            header("⚙️  GENERAL"),
            row("Snooze (minutes):", snooze),
            row("Hold on screen (sec):", autoClose),
            soundEnabled,
            flipAvatar,
            saveBtn,
        ])
        content.orientation = .vertical
        content.alignment = .leading
        content.spacing = 10
        content.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        content.translatesAutoresizingMaskIntoConstraints = false
        content.setCustomSpacing(18, after: content.views[2]) // after water block start
        content.layoutSubtreeIfNeeded()

        let w = NSWindow(contentRect: NSRect(origin: .zero, size: content.fittingSize),
                         styleMask: [.titled, .closable],
                         backing: .buffered, defer: false)
        w.title = "Glow Reminder — Settings"
        w.contentView = content
        w.center()
        w.isReleasedWhenClosed = false
        window = w
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
    }

    @objc private func saveTapped() {
        let s = Settings.shared
        s.waterEnabled = waterEnabled.state == .on
        s.waterIntervalMin = max(1, waterInterval.integerValue)
        s.waterMessage = waterMessage.stringValue.isEmpty ? s.waterMessage : waterMessage.stringValue
        s.eyeEnabled = eyeEnabled.state == .on
        s.eyeIntervalMin = max(1, eyeInterval.integerValue)
        s.eyeBreakSeconds = max(1, eyeBreak.integerValue)
        s.eyeMessage = eyeMessage.stringValue.isEmpty ? s.eyeMessage : eyeMessage.stringValue
        s.snoozeMin = max(1, snooze.integerValue)
        s.autoCloseSec = max(0, autoClose.integerValue)
        s.playSound = soundEnabled.state == .on
        s.flipAvatar = flipAvatar.state == .on
        AvatarStore.shared.reload()   // apply flip immediately
        window?.close()
        onSave?()
    }
}

// MARK: - App delegate

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var waterTimer: Timer?
    private var eyeTimer: Timer?
    private var paused = false
    private let popup = ReminderPopup()
    private let settingsWC = SettingsWindowController()
    private var pauseMenuItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        ensureAvatar()
        settingsWC.onSave = { [weak self] in self?.rescheduleTimers() }
        setupStatusItem()
        rescheduleTimers()

        // Self-test hook: `GLOW_TEST=1` fires both popups immediately so the
        // UI path can be exercised without waiting for a timer.
        if ProcessInfo.processInfo.environment["GLOW_TEST"] == "1" {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in self?.waterNow() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in self?.eyeNow() }
        }
    }

    /// On first run, seed each slot's frames from the bundle, then load them.
    private func ensureAvatar() {
        let fm = FileManager.default
        for slot in AvatarSlot.allCases {
            let dir = Paths.framesDir(slot)
            if !fm.fileExists(atPath: dir.path),
               let bundled = Bundle.main.url(forResource: slot.bundleFolder, withExtension: nil),
               fm.fileExists(atPath: bundled.path) {
                try? fm.copyItem(at: bundled, to: dir)
            }
        }
        // single-file fallback
        if !fm.fileExists(atPath: Paths.avatarURL.path),
           let bundledGif = Bundle.main.url(forResource: "avatar", withExtension: "gif") {
            try? fm.copyItem(at: bundledGif, to: Paths.avatarURL)
        }
        AvatarStore.shared.reload()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let btn = statusItem.button {
            if let url = Bundle.main.url(forResource: "menubar_icon", withExtension: "png"),
               let img = NSImage(contentsOf: url) {
                img.size = NSSize(width: 19, height: 19)
                img.isTemplate = false         // keep the bright white art (not greyed)
                btn.image = img
            } else {
                btn.image = NSImage(systemSymbolName: "chevron.left.forwardslash.chevron.right",
                                    accessibilityDescription: "Glow Reminder")
                btn.image?.isTemplate = true
            }
        }

        func symbol(_ name: String) -> NSImage? {
            NSImage(systemSymbolName: name, accessibilityDescription: nil)
        }
        func item(_ title: String, _ action: Selector, _ sym: String,
                  key: String = "") -> NSMenuItem {
            let it = NSMenuItem(title: title, action: action, keyEquivalent: key)
            it.image = symbol(sym)
            return it
        }

        let menu = NSMenu()
        menu.addItem(item("Drink water now", #selector(waterNow), "drop.fill"))
        menu.addItem(item("Eye break now", #selector(eyeNow), "eye.fill"))
        menu.addItem(.separator())
        pauseMenuItem = item("Pause reminders", #selector(togglePause), "pause.fill")
        menu.addItem(pauseMenuItem)
        menu.addItem(item("Settings", #selector(openSettings), "gearshape.fill", key: ","))
        menu.addItem(.separator())
        let avatarsItem = NSMenuItem(title: "Avatars", action: nil, keyEquivalent: "")
        avatarsItem.image = symbol("person.crop.square")
        let avatarsMenu = NSMenu()
        avatarsMenu.addItem(item("Set Water Avatar (GIF/image)…", #selector(changeWaterAvatar), "drop"))
        avatarsMenu.addItem(item("Set Eye Avatar (GIF/image)…", #selector(changeEyeAvatar), "eye"))
        avatarsMenu.addItem(.separator())
        avatarsMenu.addItem(item("Open Avatars Folder", #selector(openAvatarFolder), "folder"))
        for it in avatarsMenu.items where it.action != nil { it.target = self }
        avatarsItem.submenu = avatarsMenu
        menu.addItem(avatarsItem)
        menu.addItem(.separator())
        menu.addItem(item("About", #selector(about), "info.circle"))
        menu.addItem(item("Quit", #selector(NSApplication.terminate(_:)), "power", key: "q"))
        for item in menu.items where item.action != nil && item.action != #selector(NSApplication.terminate(_:)) {
            item.target = self
        }
        statusItem.menu = menu
    }

    // --- scheduling ---

    private func rescheduleTimers() {
        waterTimer?.invalidate(); waterTimer = nil
        eyeTimer?.invalidate(); eyeTimer = nil
        guard !paused else { return }
        let s = Settings.shared
        if s.waterEnabled {
            waterTimer = makeTimer(minutes: s.waterIntervalMin) { [weak self] in self?.waterNow() }
        }
        if s.eyeEnabled {
            eyeTimer = makeTimer(minutes: s.eyeIntervalMin) { [weak self] in self?.eyeNow() }
        }
    }

    private func makeTimer(minutes: Int, repeats: Bool = true, _ fire: @escaping () -> Void) -> Timer {
        let t = Timer(timeInterval: Double(minutes) * 60.0, repeats: repeats) { _ in fire() }
        RunLoop.main.add(t, forMode: .common)
        return t
    }

    // --- actions ---

    @objc private func waterNow() {
        let s = Settings.shared
        popup.show(slot: .water, message: s.waterMessage, buttonTitle: s.waterButton,
                   countdownSeconds: nil, playSound: s.playSound,
                   holdSeconds: s.autoCloseSec) { [weak self] in
            self?.snooze { self?.waterNow() }
        }
    }

    @objc private func eyeNow() {
        let s = Settings.shared
        popup.show(slot: .eye, message: s.eyeMessage, buttonTitle: s.eyeButton,
                   countdownSeconds: s.eyeBreakSeconds, playSound: s.playSound,
                   holdSeconds: s.autoCloseSec) { [weak self] in
            self?.snooze { self?.eyeNow() }
        }
    }

    private func snooze(_ action: @escaping () -> Void) {
        _ = makeTimer(minutes: Settings.shared.snoozeMin, repeats: false, action)
    }

    @objc private func togglePause() {
        paused.toggle()
        pauseMenuItem.title = paused ? "Resume reminders" : "Pause reminders"
        pauseMenuItem.image = NSImage(systemSymbolName: paused ? "play.fill" : "pause.fill",
                                      accessibilityDescription: nil)
        statusItem.button?.alphaValue = paused ? 0.4 : 1.0
        rescheduleTimers()
    }

    @objc private func openSettings() { settingsWC.show() }

    @objc private func changeWaterAvatar() { changeAvatar(.water) }
    @objc private func changeEyeAvatar() { changeAvatar(.eye) }

    private func changeAvatar(_ slot: AvatarSlot) {
        let panel = NSOpenPanel()
        panel.title = "Choose your \(slot.title) avatar"
        panel.message = "Pick an animated GIF (recommended) or a PNG/JPG for the "
            + "\(slot.title.lowercased()) reminder. For a transparent video, run "
            + "make_avatar.sh \(slot.rawValue) <video> instead."
        panel.allowedContentTypes = [.gif, .png, .jpeg, .tiff]
        panel.allowsMultipleSelection = false
        NSApp.activate(ignoringOtherApps: true)
        guard panel.runModal() == .OK, let src = panel.url else { return }
        let fm = FileManager.default
        // A single picked file takes over this slot: drop its frame sequence.
        try? fm.removeItem(at: Paths.framesDir(slot))
        try? fm.removeItem(at: Paths.gifURL(slot))
        do {
            try fm.copyItem(at: src, to: Paths.gifURL(slot))
            AvatarStore.shared.reload()
            let a = NSAlert()
            a.messageText = "\(slot.title) avatar updated!"
            a.informativeText = "It will appear on the next \(slot.title.lowercased()) reminder."
            a.runModal()
        } catch {
            let a = NSAlert()
            a.messageText = "Could not set that avatar"
            a.informativeText = error.localizedDescription
            a.runModal()
        }
    }

    @objc private func openAvatarFolder() {
        NSWorkspace.shared.activateFileViewerSelecting([Paths.supportDir])
    }

    @objc private func about() {
        let a = NSAlert()
        a.messageText = "Glow Reminder"
        a.informativeText = """
        Gentle reminders to drink water and rest your eyes (20/20/20), \
        with your own animated avatar.

        • Set intervals & messages in Settings…
        • Swap the avatar with Change Avatar… (use your own GIF)

        Stay hydrated & keep glowing ✨
        """
        a.runModal()
    }
}

// MARK: - Entry point

let app = NSApplication.shared
app.setActivationPolicy(.accessory) // menu-bar only, no dock icon
let delegate = AppDelegate()
app.delegate = delegate
app.run()
