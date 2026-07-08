const $ = (id) => document.getElementById(id);
let dismissed = false;

function dismiss() {
  if (dismissed) return; dismissed = true;
  document.body.classList.add('fade');
  setTimeout(() => window.glow.dismiss(), 300);
}
// click anywhere closes it
window.addEventListener('mousedown', dismiss);

function blip() {
  try {
    const ac = new (window.AudioContext || window.webkitAudioContext)();
    const o = ac.createOscillator(), g = ac.createGain();
    o.type = 'sine'; o.frequency.value = 660;
    g.gain.setValueAtTime(0.0001, ac.currentTime);
    g.gain.exponentialRampToValueAtTime(0.15, ac.currentTime + 0.02);
    g.gain.exponentialRampToValueAtTime(0.0001, ac.currentTime + 0.28);
    o.connect(g).connect(ac.destination); o.start(); o.stop(ac.currentTime + 0.3);
  } catch {}
}

window.glow.onInit((d) => {
  document.body.classList.add(d.side === 'right' ? 'right' : 'left');
  if (d.flip) document.body.classList.add('flip');
  $('file').textContent = d.filename;
  $('msg').textContent = d.message;

  const avatar = $('avatar');
  const card = $('card');
  const count = $('count');

  // ---- avatar: frame sequence (play once, freeze) or single gif/image ----
  let animDuration = 0, revealDelay = 0;
  if (d.frames && d.frames.length > 1) {
    const imgs = d.frames.map((u) => { const i = new Image(); i.src = u; return i; });
    avatar.src = d.frames[0];
    const fps = d.fps || 15;
    animDuration = d.frames.length / fps;
    revealDelay = (d.reveal || 0) / fps;
    let idx = 0;
    const timer = setInterval(() => {
      if (idx + 1 < d.frames.length) { idx++; avatar.src = d.frames[idx]; }
      else clearInterval(timer);               // freeze on last frame
    }, 1000 / fps);
  } else if (d.single) {
    avatar.src = d.single;                       // gif animates natively
  }

  // ---- reveal the card at the "action" moment ----
  function reveal() {
    card.classList.remove('hidden');
    if (d.playSound) blip();
    if (d.countdownSeconds) startCountdown(d.countdownSeconds);
  }
  if (revealDelay > 0.05) setTimeout(reveal, revealDelay * 1000);
  else reveal();

  // ---- eye-break countdown ----
  function startCountdown(secs) {
    count.classList.remove('hidden');
    let left = secs;
    count.textContent = `// resting — ${left}s`;
    const t = setInterval(() => {
      left--;
      if (left <= 0) { clearInterval(t); count.textContent = '// done ✓'; count.classList.add('done'); }
      else count.textContent = `// resting — ${left}s`;
    }, 1000);
  }

  // ---- auto-dismiss: play once, hold, fade out ----
  let dismissDelay = animDuration + Math.max(0, d.holdSeconds || 0);
  if (d.countdownSeconds)
    dismissDelay = Math.max(dismissDelay, revealDelay + d.countdownSeconds + 2);
  setTimeout(dismiss, dismissDelay * 1000);
});
