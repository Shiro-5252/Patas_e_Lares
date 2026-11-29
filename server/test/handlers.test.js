const test = require('node:test');
const assert = require('node:assert/strict');
const { handleRequestNotification, handleBroadcast } = require('../lib/handlers');

/** Armazenamento e envio falsos, em memória. */
function fakes({ request, roles = {}, tokens = {}, recipients = [] } = {}) {
  const calls = { sent: [], multicast: [], marked: [], cleared: [], saved: [], inbox: [] };
  const store = {
    getRequest: async () => request ?? null,
    getUserRole: async (uid) => roles[uid] ?? null,
    getFcmToken: async (uid) => tokens[uid] ?? null,
    markNotified: async (id, status) => {
      calls.marked.push(status);
      if (request) request.lastNotified = status;
    },
    clearFcmToken: async (uid) => calls.cleared.push(uid),
    getRecipients: async () => recipients,
    saveNotification: async (n) => calls.inbox.push(n),
    saveNotifications: async (list) => calls.inbox.push(...list),
    saveBroadcast: async (b) => calls.saved.push(b),
  };
  const push = {
    send: async (msg) => calls.sent.push(msg),
    sendMulticast: async (msg) => {
      calls.multicast.push(msg.tokens.length);
      return { successCount: msg.tokens.length, failureCount: 0 };
    },
    isInvalidToken: (err) => err && err.code === 'invalid-token',
  };
  return { store, push, calls };
}

const pending = () => ({
  animalName: 'Bolinha',
  adopterId: 'u1',
  organizationId: 'org1',
  status: 'pending',
  organizationResponse: '',
  pickupDate: null,
});

test('novo pedido: a organização é avisada e o estado fica marcado', async () => {
  const f = fakes({ request: pending(), tokens: { org1: 'tok-org' } });
  const out = await handleRequestNotification({ uid: 'u1', requestId: 'r1', ...f });
  assert.equal(out.status, 200);
  assert.equal(out.body.sent, true);
  assert.equal(f.calls.sent[0].token, 'tok-org');
  assert.equal(f.calls.sent[0].route, '/adoption/r1');
  assert.deepEqual(f.calls.marked, ['pending']);
  // fica também na caixa de entrada da organização, com id fixo
  assert.equal(f.calls.inbox.length, 1);
  assert.equal(f.calls.inbox[0].id, 'r1_pending');
  assert.equal(f.calls.inbox[0].userId, 'org1');
  assert.equal(f.calls.inbox[0].route, '/adoption/r1');
});

test('chamadas repetidas não duplicam a notificação', async () => {
  const f = fakes({ request: pending(), tokens: { org1: 'tok-org' } });
  await handleRequestNotification({ uid: 'u1', requestId: 'r1', ...f });
  const again = await handleRequestNotification({ uid: 'u1', requestId: 'r1', ...f });
  assert.equal(again.body.sent, false);
  assert.equal(again.body.reason, 'already-notified');
  assert.equal(f.calls.sent.length, 1);
});

test('quem não faz parte do pedido recebe 403', async () => {
  const f = fakes({ request: pending(), roles: { intruso: 'adopter' } });
  const out = await handleRequestNotification({ uid: 'intruso', requestId: 'r1', ...f });
  assert.equal(out.status, 403);
  assert.equal(f.calls.sent.length, 0);
});

test('o administrador também pode pedir a notificação', async () => {
  const f = fakes({ request: pending(), roles: { adm: 'admin' }, tokens: { org1: 't' } });
  const out = await handleRequestNotification({ uid: 'adm', requestId: 'r1', ...f });
  assert.equal(out.body.sent, true);
});

test('pedido inexistente devolve 404', async () => {
  const f = fakes({ request: null });
  const out = await handleRequestNotification({ uid: 'u1', requestId: 'zzz', ...f });
  assert.equal(out.status, 404);
});

test('mudança de estado avisa o outro lado', async () => {
  const request = { ...pending(), status: 'approved', lastNotified: 'pending' };
  const f = fakes({ request, tokens: { u1: 'tok-adotante' } });
  const out = await handleRequestNotification({ uid: 'org1', requestId: 'r1', ...f });
  assert.equal(out.body.sent, true);
  assert.equal(f.calls.sent[0].token, 'tok-adotante');
  assert.equal(f.calls.sent[0].title, 'Pedido aprovado');
});

test('sem token do destinatário não envia mas marca o estado', async () => {
  const f = fakes({ request: pending() });
  const out = await handleRequestNotification({ uid: 'u1', requestId: 'r1', ...f });
  assert.equal(out.body.reason, 'no-token');
  assert.deepEqual(f.calls.marked, ['pending']);
  // sem token não há push, mas a notificação fica na caixa de entrada
  assert.equal(f.calls.inbox.length, 1);
});

test('token inválido é apagado', async () => {
  const f = fakes({ request: pending(), tokens: { org1: 'velho' } });
  f.push.send = async () => {
    const err = new Error('x');
    err.code = 'invalid-token';
    throw err;
  };
  const out = await handleRequestNotification({ uid: 'u1', requestId: 'r1', ...f });
  assert.equal(out.body.reason, 'invalid-token');
  assert.deepEqual(f.calls.cleared, ['org1']);
});

test('erro de envio desconhecido não marca o estado', async () => {
  const f = fakes({ request: pending(), tokens: { org1: 'tok' } });
  f.push.send = async () => {
    throw new Error('rede em baixo');
  };
  await assert.rejects(handleRequestNotification({ uid: 'u1', requestId: 'r1', ...f }));
  assert.deepEqual(f.calls.marked, []);
});

test('aviso do admin: só o administrador envia', async () => {
  const f = fakes({ roles: { u1: 'adopter' } });
  const out = await handleBroadcast({
    uid: 'u1',
    input: { title: 'x', message: 'y', audience: 'all' },
    ...f,
  });
  assert.equal(out.status, 403);
});

test('aviso do admin: valida os dados', async () => {
  const f = fakes({ roles: { adm: 'admin' } });
  const out = await handleBroadcast({ uid: 'adm', input: { title: '', message: 'y', audience: 'all' }, ...f });
  assert.equal(out.status, 400);
});

test('aviso do admin: envia em blocos e guarda o histórico', async () => {
  const f = fakes({
    roles: { adm: 'admin' },
    recipients: Array.from({ length: 1200 }, (_, i) => ({ uid: `u${i}`, token: `t${i}` })),
  });
  const out = await handleBroadcast({
    uid: 'adm',
    input: { title: 'Olá', message: 'Novidades', audience: 'all' },
    ...f,
  });
  assert.equal(out.status, 200);
  assert.deepEqual(f.calls.multicast, [500, 500, 200]);
  assert.equal(out.body.sent, 1200);
  assert.equal(f.calls.saved[0].sentCount, 1200);
  assert.equal(f.calls.saved[0].createdBy, 'adm');
  assert.equal(f.calls.inbox.length, 1200);
});

test('aviso do admin: quem não tem token recebe-o só na caixa de entrada', async () => {
  const f = fakes({
    roles: { adm: 'admin' },
    recipients: [
      { uid: 'a', token: 'ta' },
      { uid: 'b', token: null },
    ],
  });
  const out = await handleBroadcast({
    uid: 'adm',
    input: { title: 'Olá', message: 'Novidades', audience: 'all' },
    ...f,
  });
  assert.equal(out.body.sent, 1);
  assert.deepEqual(f.calls.multicast, [1]);
  assert.deepEqual(f.calls.inbox.map((n) => n.userId), ['a', 'b']);
  assert.equal(f.calls.inbox[0].type, 'broadcast');
});
