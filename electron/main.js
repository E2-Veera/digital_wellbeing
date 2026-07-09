// Glow Reminder — cross-platform (macOS / Windows / Linux) tray app.
const { app, Tray, Menu, BrowserWindow, screen, nativeImage, ipcMain, dialog, shell } =
  require('electron');
const path = require('path');
const fs = require('fs');
const { pathToFileURL } = require('url');

const ASSETS = path.join(__dirname, 'assets');
const isMac = process.platform === 'darwin';

// Ubuntu 24.04+ restricts unprivileged user namespaces (AppArmor), which makes
// Electron's sandbox abort on launch. This app renders only local content, so
// disabling the sandbox on Linux is safe and lets it run on every distro.
if (process.platform === 'linux') {
  app.commandLine.appendSwitch('no-sandbox');
  app.commandLine.appendSwitch('disable-gpu-sandbox');
}

// ---------------------------------------------------------------- settings
const DEFAULTS = {
  waterEnabled: true, waterIntervalMin: 45,
  waterMessage: 'Time to drink water to keep your skin glowing!',
  eyeEnabled: true, eyeIntervalMin: 20, eyeBreakSeconds: 20,
  eyeMessage: 'Look 20 feet away for 20 seconds — rest your eyes.',
  holdSeconds: 5, playSound: true, flipAvatar: false,
  avatar_water: null, avatar_eye: null,
};
let settings = { ...DEFAULTS };
const settingsFile = () => path.join(app.getPath('userData'), 'settings.json');
function loadSettings() {
  try { settings = { ...DEFAULTS, ...JSON.parse(fs.readFileSync(settingsFile(), 'utf8')) }; }
  catch { settings = { ...DEFAULTS }; }
}
function saveSettings() {
  try { fs.writeFileSync(settingsFile(), JSON.stringify(settings, null, 2)); } catch {}
}

// ---------------------------------------------------------------- avatars
function loadAvatar(slot) {
  const override = settings['avatar_' + slot];
  if (override && fs.existsSync(override)) {
    return { single: pathToFileURL(override).href, frames: [], fps: 15, reveal: 0 };
  }
  const dir = path.join(ASSETS, 'avatar_' + slot);
  let frames = [];
  try {
    frames = fs.readdirSync(dir)
      .filter(f => /^frame_\d+\.png$/.test(f)).sort()
      .map(f => pathToFileURL(path.join(dir, f)).href);
  } catch {}
  let fps = 15, reveal = 0;
  try { fps = parseFloat(fs.readFileSync(path.join(dir, 'fps.txt'), 'utf8')) || 15; } catch {}
  try { reveal = parseInt(fs.readFileSync(path.join(dir, 'reveal.txt'), 'utf8')) || 0; } catch {}
  return { single: null, frames, fps, reveal };
}

// ---------------------------------------------------------------- windows
let tray, popupWin, settingsWin;
let waterTimer, eyeTimer, paused = false;

function armWater() {
  clearTimeout(waterTimer);
  if (!paused && settings.waterEnabled)
    waterTimer = setTimeout(() => { showReminder('water'); armWater(); },
                            settings.waterIntervalMin * 60000);
}
function armEye() {
  clearTimeout(eyeTimer);
  if (!paused && settings.eyeEnabled)
    eyeTimer = setTimeout(() => { showReminder('eye'); armEye(); },
                          settings.eyeIntervalMin * 60000);
}
function rearm() { armWater(); armEye(); }

function showReminder(slot) {
  if (popupWin) { try { popupWin.close(); } catch {} popupWin = null; }
  const av = loadAvatar(slot);
  const side = slot === 'water' ? 'right' : 'left';
  const W = 520, H = 340, margin = 24;
  const wa = screen.getPrimaryDisplay().workArea;
  const x = side === 'right' ? wa.x + wa.width - W - margin : wa.x + margin;
  const y = wa.y + wa.height - H - margin;

  popupWin = new BrowserWindow({
    width: W, height: H, x, y,
    frame: false, transparent: true, resizable: false, movable: false,
    minimizable: false, maximizable: false, skipTaskbar: true, alwaysOnTop: true,
    focusable: false, hasShadow: false, show: false,
    webPreferences: { preload: path.join(__dirname, 'preload.js'), contextIsolation: true },
  });
  popupWin.setAlwaysOnTop(true, 'screen-saver');
  try { popupWin.setVisibleOnAllWorkspaces(true, { visibleOnFullScreen: true }); } catch {}
  popupWin.loadFile(path.join(__dirname, 'renderer', 'popup.html'));

  const data = {
    slot, side,
    message: slot === 'water' ? settings.waterMessage : settings.eyeMessage,
    filename: slot === 'water' ? 'hydrate.sh' : 'eyes.sh',
    frames: av.frames, single: av.single, fps: av.fps, reveal: av.reveal,
    holdSeconds: settings.holdSeconds, playSound: settings.playSound, flip: settings.flipAvatar,
    countdownSeconds: slot === 'eye' ? settings.eyeBreakSeconds : null,
  };
  popupWin.webContents.on('did-finish-load', () => popupWin.webContents.send('init', data));
  popupWin.once('ready-to-show', () => popupWin.showInactive());
}

function openSettings() {
  if (settingsWin) { settingsWin.focus(); return; }
  settingsWin = new BrowserWindow({
    width: 470, height: 640, resizable: false, title: 'Glow Reminder — Settings',
    icon: path.join(ASSETS, 'icon.png'),
    webPreferences: { preload: path.join(__dirname, 'preload.js'), contextIsolation: true },
  });
  settingsWin.setMenuBarVisibility(false);
  settingsWin.loadFile(path.join(__dirname, 'renderer', 'settings.html'));
  settingsWin.webContents.on('did-finish-load',
    () => settingsWin.webContents.send('settings', settings));
  settingsWin.on('closed', () => settingsWin = null);
}

async function pickAvatar(slot) {
  const res = await dialog.showOpenDialog({
    title: `Choose your ${slot} avatar`,
    message: 'Pick an animated GIF (recommended) or a transparent PNG.',
    properties: ['openFile'],
    filters: [{ name: 'Avatar', extensions: ['gif', 'png', 'jpg', 'jpeg', 'webp'] }],
  });
  if (res.canceled || !res.filePaths[0]) return;
  settings['avatar_' + slot] = res.filePaths[0];
  saveSettings();
  dialog.showMessageBox({ message: `${slot[0].toUpperCase() + slot.slice(1)} avatar updated!`,
    detail: 'It will appear on the next reminder.' });
}

function showAbout() {
  dialog.showMessageBox({
    title: 'Glow Reminder', message: 'Glow Reminder',
    detail: 'Gentle reminders to drink water and rest your eyes (20/20/20),\n' +
      'with your own animated avatar.\n\nStay hydrated & keep glowing ✨',
    buttons: ['OK'],
  });
}

// ---------------------------------------------------------------- tray
function buildTray() {
  let img;
  if (isMac) {
    img = nativeImage.createFromPath(path.join(ASSETS, 'trayTemplate.png'))
      .resize({ width: 18, height: 18 });
    img.setTemplateImage(true);
  } else {
    img = nativeImage.createFromPath(path.join(ASSETS, 'tray.png'))
      .resize({ width: 16, height: 16 });
  }
  tray = new Tray(img);
  tray.setToolTip('Glow Reminder');
  updateMenu();
}
function updateMenu() {
  tray.setContextMenu(Menu.buildFromTemplate([
    { label: 'Drink water now', click: () => showReminder('water') },
    { label: 'Eye break now', click: () => showReminder('eye') },
    { type: 'separator' },
    { label: paused ? 'Resume reminders' : 'Pause reminders',
      click: () => { paused = !paused; rearm(); updateMenu(); } },
    { label: 'Settings…', click: openSettings },
    { type: 'separator' },
    { label: 'Avatars', submenu: [
      { label: 'Set Water Avatar…', click: () => pickAvatar('water') },
      { label: 'Set Eye Avatar…', click: () => pickAvatar('eye') },
      { type: 'separator' },
      { label: 'Reset avatars to default',
        click: () => { settings.avatar_water = null; settings.avatar_eye = null; saveSettings(); } },
    ] },
    { type: 'separator' },
    { label: 'About', click: showAbout },
    { label: 'Quit', click: () => app.quit() },
  ]));
}

// ---------------------------------------------------------------- ipc
ipcMain.on('dismiss', () => { if (popupWin) { try { popupWin.close(); } catch {} popupWin = null; } });
ipcMain.on('save-settings', (_e, s) => {
  settings = { ...settings, ...s }; saveSettings(); rearm();
  if (settingsWin) settingsWin.close();
});

// ---------------------------------------------------------------- lifecycle
if (!app.requestSingleInstanceLock()) { app.quit(); }
app.whenReady().then(() => {
  loadSettings();
  buildTray();
  rearm();
  if (isMac && app.dock) app.dock.hide();  // menu-bar only on macOS

  // self-test: `GLOW_TEST=1 npm start` fires both popups so the UI can be checked
  if (process.env.GLOW_TEST === '1') {
    setTimeout(() => showReminder('water'), 500);
    setTimeout(() => showReminder('eye'), 1500);
  }
});
app.on('window-all-closed', () => {});      // stay alive in the tray
