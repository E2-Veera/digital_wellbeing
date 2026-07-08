const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('glow', {
  onInit: (cb) => ipcRenderer.on('init', (_e, data) => cb(data)),
  onSettings: (cb) => ipcRenderer.on('settings', (_e, s) => cb(s)),
  dismiss: () => ipcRenderer.send('dismiss'),
  saveSettings: (s) => ipcRenderer.send('save-settings', s),
});
