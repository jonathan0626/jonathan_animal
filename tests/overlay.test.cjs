const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const fs = require('node:fs');
const vm = require('node:vm');

test('overlay clamps progress, treats names as text and clears a cancelled hold', () => {
  const nodes = {};
  const dial = { setAttribute(k, v) { this[k] = v; } };
  let dispatch;
  const context = {
    window: { addEventListener(name, fn) { if (name === 'message') dispatch = data => fn({ data }); } },
    document: {
      getElementById(id) {
        return nodes[id] = {
          hidden: id === 'container',
          querySelector() { return dial; },
          setAttribute(k, v) { this[k] = v; },
        };
      },
    },
  };
  vm.runInNewContext(fs.readFileSync(path.join(__dirname, '../html/app.js'), 'utf8'), context);
  dispatch(null);
  dispatch({ action: 'show', label: '<b>鹿</b>', key: 'E' });
  assert.equal(nodes.container.hidden, false);
  assert.equal(nodes.label.textContent, '<b>鹿</b>');
  assert.equal(nodes.key.textContent, 'E');
  for (const [input, result] of [[-1, 0], [53.6, 54], [NaN, 54], [123, 100]]) {
    dispatch({ action: 'update', value: input });
    assert.equal(nodes['progress-text'].textContent, result + '%');
    assert.equal(nodes.progress['stroke-dashoffset'], 100 - result);
    assert.equal(dial['aria-valuenow'], result);
  }
  dispatch({ action: 'hide' });
  dispatch({ action: 'update', value: 80 });
  assert.equal(nodes.container.hidden, true);
  assert.equal(nodes['progress-text'].textContent, '0%');
  dispatch({ action: 'show', label: '鹿', value: 57 });
  assert.equal(nodes['progress-text'].textContent, '57%');
  assert.equal(dial['aria-valuenow'], 57);
  dispatch({ action: 'show' });
  assert.equal(nodes.container.hidden, false);
  assert.equal(nodes['progress-text'].textContent, '0%');
});
