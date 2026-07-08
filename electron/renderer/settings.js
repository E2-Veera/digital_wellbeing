const boolIds = ['waterEnabled', 'eyeEnabled', 'playSound', 'flipAvatar'];
const numIds = ['waterIntervalMin', 'eyeIntervalMin', 'eyeBreakSeconds', 'holdSeconds'];
const txtIds = ['waterMessage', 'eyeMessage'];
const el = (id) => document.getElementById(id);

window.glow.onSettings((s) => {
  boolIds.forEach((k) => el(k).checked = !!s[k]);
  numIds.forEach((k) => el(k).value = s[k]);
  txtIds.forEach((k) => el(k).value = s[k] || '');
});

el('save').addEventListener('click', () => {
  const out = {};
  boolIds.forEach((k) => out[k] = el(k).checked);
  numIds.forEach((k) => out[k] = Math.max(0, parseInt(el(k).value) || 0));
  txtIds.forEach((k) => out[k] = el(k).value.trim());
  window.glow.saveSettings(out);
});
