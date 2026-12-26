const panel = document.getElementById('container');
const dial = panel.querySelector('.dial');
const ring = document.getElementById('progress');
const percent = document.getElementById('progress-text');
const animal = document.getElementById('label');
const key = document.getElementById('key');

function progress(value) {
  if (!Number.isFinite(value)) return;
  const amount = Math.round(Math.max(0, Math.min(value, 100)));
  ring.setAttribute('stroke-dashoffset', 100 - amount);
  dial.setAttribute('aria-valuenow', amount);
  percent.textContent = amount + '%';
}

window.addEventListener('message', ({ data }) => {
  if (!data) return;
  if (data.action === 'show') {
    animal.textContent = typeof data.label === 'string' && data.label.trim() ? data.label : '野生動物';
    key.textContent = typeof data.key === 'string' && data.key.length === 1 ? data.key : 'E';
    progress(Number.isFinite(data.value) ? data.value : 0);
    panel.hidden = false;
  } else if (data.action === 'hide') {
    panel.hidden = true;
    progress(0);
  } else if (data.action === 'update' && !panel.hidden) {
    progress(data.value);
  }
});

if (typeof GetParentResourceName === 'function') {
  fetch('https://' + GetParentResourceName() + '/ready', {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}'
  }).catch(() => {}); // Normal capture events still work if no hold was restored.
}
