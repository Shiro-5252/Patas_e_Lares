const test = require('node:test');
const assert = require('node:assert/strict');
const { notificationForRequestState, validateBroadcast, isAudience, chunk } = require('../lib/messages');

const base = {
  animalName: 'Bolinha',
  adopterId: 'u1',
  organizationId: 'org1',
  status: 'pending',
  organizationResponse: '',
  pickupDate: null,
};

test('pedido pendente avisa a organização e abre o pedido', () => {
  const n = notificationForRequestState(base, 'r1');
  assert.equal(n.uid, 'org1');
  assert.equal(n.route, '/adoption/r1');
  assert.match(n.body, /Bolinha/);
});

test('pedido aprovado avisa o adotante com a data de recolha', () => {
  const pickup = { toDate: () => new Date('2026-12-05T14:30:00Z') };
  const n = notificationForRequestState({ ...base, status: 'approved', pickupDate: pickup }, 'r1');
  assert.equal(n.uid, 'u1');
  assert.equal(n.title, 'Pedido aprovado');
  assert.match(n.body, /14:30/);
});

test('pedido rejeitado inclui o motivo', () => {
  const n = notificationForRequestState(
    { ...base, status: 'rejected', organizationResponse: 'Já há outra adoção' },
    'r1',
  );
  assert.equal(n.uid, 'u1');
  assert.match(n.body, /Motivo: Já há outra adoção/);
});

test('adoção concluída avisa o adotante', () => {
  const n = notificationForRequestState({ ...base, status: 'completed' }, 'r1');
  assert.equal(n.title, 'Adoção concluída');
  assert.equal(n.uid, 'u1');
});

test('cancelamento avisa a organização', () => {
  const n = notificationForRequestState({ ...base, status: 'cancelled' }, 'r1');
  assert.equal(n.uid, 'org1');
  assert.equal(n.title, 'Pedido cancelado');
});

test('estado desconhecido não gera notificação', () => {
  assert.equal(notificationForRequestState({ ...base, status: 'xyz' }, 'r1'), null);
});

test('validateBroadcast limpa e valida os dados', () => {
  const ok = validateBroadcast({ title: '  Olá ', message: ' Novidades ', audience: 'all' });
  assert.deepEqual(ok, { ok: true, value: { title: 'Olá', message: 'Novidades', audience: 'all' } });
});

test('validateBroadcast recusa dados inválidos', () => {
  assert.equal(validateBroadcast({ title: '', message: 'x', audience: 'all' }).ok, false);
  assert.equal(validateBroadcast({ title: 'x', message: 'a'.repeat(241), audience: 'all' }).ok, false);
  assert.equal(validateBroadcast({ title: 'x', message: 'y', audience: 'todos' }).ok, false);
  assert.equal(validateBroadcast(undefined).ok, false);
});

test('audiências válidas', () => {
  assert.ok(isAudience('organization'));
  assert.ok(!isAudience('todos'));
});

test('chunk divide em blocos de 500', () => {
  const parts = chunk(Array.from({ length: 1200 }, (_, i) => i), 500);
  assert.deepEqual(parts.map((p) => p.length), [500, 500, 200]);
});
