// All interactions change fixed examples on this page. No keyboard monitoring or network access.
const hero = document.querySelector('.toggle');
const heading = document.querySelector('#example');
const desktop = document.querySelector('.desktop');
const demoSwitch = document.querySelector('.mac-toggle');
const note = document.querySelector('.note-text');
const original = note.cloneNode(true);
const historyButton = document.querySelector('.history-link');
const historyPanel = document.querySelector('#history');

hero.hidden = false;
function toggleCorrection() {
  const active = demoSwitch.getAttribute('aria-checked') !== 'true';
  for (const button of [hero, demoSwitch]) button.setAttribute('aria-checked', String(active));
  heading.classList.toggle('plain', !active);
  heading.querySelector('.voice').textContent = active ? 'J’écris en français.' : 'Jecris en francais.';
  desktop.classList.toggle('paused', !active);
  document.querySelector('#status').textContent = active ? 'Actif · corrige pendant la frappe' : 'En pause';
  const copy = original.cloneNode(true);
  if (!active) {
    for (const mark of copy.querySelectorAll('mark')) {
      mark.replaceWith(mark.textContent.normalize('NFD').replace(/[\u0300-\u036f’]/g, ''));
    }
  }
  note.replaceChildren(...copy.childNodes);
}

hero.addEventListener('click', toggleCorrection);
demoSwitch.addEventListener('click', toggleCorrection);

historyButton.addEventListener('click', () => {
  historyPanel.hidden = !historyPanel.hidden;
  historyButton.setAttribute('aria-expanded', String(!historyPanel.hidden));
});

const examples = [
  [['Je verifie le fichier.', 'Je vérifie le fichier.'], ['Jai verifie le fichier.', 'J’ai vérifié le fichier.']],
  [['La reunion est a midi.', 'La réunion est à midi.'], ['Merci, a demain !', 'Merci, à demain !']],
  [['Cest deja fait.', 'C’est déjà fait.'], ['Jecris en francais.', 'J’écris en français.']],
];

function pair([before, after]) {
  const row = document.createElement('div');
  const old = document.createElement('s');
  old.textContent = before;
  const fixed = document.createElement('p');
  for (const char of after) {
    if ('’éàç'.includes(char)) {
      const change = document.createElement('em');
      change.textContent = char;
      fixed.append(change);
    } else fixed.append(char);
  }
  row.append(old, fixed);
  return row;
}

const choices = document.querySelectorAll('.choices button');
for (const button of choices) {
  button.addEventListener('click', () => {
    for (const choice of choices) choice.setAttribute('aria-pressed', String(choice === button));
    document.querySelector('.writing').replaceChildren(...examples[button.dataset.case].map(pair));
  });
}
