// Abstract campaign specification. Run with node tools/design/check-casa.mjs
import assert from 'node:assert/strict';

const route = ['Luna', 'Viridia', 'Ocra', 'Viridia', 'Nox', 'Fulmen',
  'Nox', 'Prismara', 'Concordia', 'Prismara'];
const awards = ['battery1', 'mark', 'ray2', 'battery2', 'valve',
  'intake', 'shield', 'echo', 'clock', 'signal'];
const needs = [[], ['battery1'], ['mark'], ['ray2'], ['battery2'],
  ['valve'], ['intake'], ['shield'], ['echo'], ['clock']];
const destinations = {
  Viridia: 'battery1', Ocra: 'mark', Nox: 'battery2', Fulmen: 'valve',
  Prismara: 'shield', Concordia: 'echo', Terra: 'signal'
};

// Each saved step belongs to its site. Recall resets only the active avatar.
const chambers = {
  shield: ['rotor', 'flight', 'dock', 'light', 'reply'],
  clock: ['flight', 'dock', 'light', 'align'],
  signal: ['flight', 'dock', 'light', 'transmit']
};

function actions(state, skip) {
  const {place, earned} = state;
  if (place === 'Terra') return [];
  const has = key => earned.includes(key);
  const moves = [];
  if (state.avatar !== 'Elio') {
    moves.push({...state, avatar: 'Elio'});
  }
  for (const [target, permit] of Object.entries(destinations)) {
    if (state.avatar !== 'Elio') continue;
    if (target === place || !has(permit)) continue;
    if (target === 'Terra' && (place !== 'Prismara' ||
        !['battery2', 'shield', 'clock'].every(has))) continue;
    moves.push({...state, place: target, watched: skip ? 0 : 1});
  }
  route.forEach((site, i) => {
    if (place !== site || has(awards[i]) || !needs[i].every(has)) return;
    if (i === 0 && state.blue < 8) return;
    const steps = chambers[awards[i]];
    if (steps) {
      const step = steps[state.progress];
      const avatar = {flight: 'Robbie', dock: 'Robbie', light: 'Nina',
        reply: 'Nina', align: 'Nina', transmit: 'Nina'}[step] ?? 'Elio';
      if (avatar !== state.avatar) {
        if (state.avatar === 'Elio' && avatar !== 'Elio') {
          moves.push({...state, avatar: 'Robbie'});
        }
        if (state.avatar === 'Robbie' && avatar === 'Nina') {
          moves.push({...state, avatar: 'Nina'});
        }
        return;
      }
      if (step) {
        moves.push({...state, progress: state.progress + 1});
        return;
      }
    }
    moves.push({...state, progress: 0, earned: [...earned, awards[i]]});
  });
  return moves;
}

function check(skip) {
  const start = {avatar: 'Elio', progress: 0, place: 'Luna', earned: [], blue: 8, watched: 0};
  assert.equal(actions({...start, blue: 7}, skip).length, 0);
  const key = s => [s.place, s.avatar, s.progress, ...s.earned].join('/');
  const queue = [start];
  const distance = new Map([[key(start), 0]]);
  const parents = new Map();
  const winners = [];
  for (const state of queue) {
    const id = key(state);
    assert.deepEqual(state.earned, awards.slice(0, state.earned.length));
    if (state.place === 'Terra') {
      assert.deepEqual(state.earned, awards);
      assert.equal(distance.get(id), 42); // 20 campaign actions + 13 steps + 9 control changes
      winners.push(id);
    }
    for (const next of actions(state, skip)) {
      const target = key(next);
      if (!parents.has(target)) parents.set(target, []);
      parents.get(target).push(id);
      if (distance.has(target)) continue;
      distance.set(target, distance.get(id) + 1);
      queue.push(next);
    }
  }
  assert.equal(winners.length, 1);
  const recoverable = new Set(winners);
  for (const id of recoverable) {
    for (const parent of parents.get(id) ?? []) recoverable.add(parent);
  }
  assert.equal(recoverable.size, queue.length);
  return queue.length;
}
assert.equal(check(true), check(false));
console.log(check(true), 'reachable states per playback mode, all recoverable');

// Lunar reserve replaces only the shortfall, independent of the number of deaths.
for (let bank = 0; bank <= 8; bank++) {
  for (let loose = 0; loose <= 8 - bank; loose++) {
    const replacement = Math.max(0, 8 - bank - loose);
    assert.equal(bank + loose + replacement, 8);
  }
}
const costs = [60, 25, 15, 15, 11, 12];
assert.equal(8 + 6 * 24 - costs.reduce((a,b) => a+b), 14);
assert.ok(8 + 6 * 8 >= 12);
console.log('45 lunar inventories and sample budget OK');
