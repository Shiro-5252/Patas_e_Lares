const test = require('node:test');
const assert = require('node:assert/strict');
const { healthStatus } = require('../lib/health');

test('sem a variável de ambiente, o Firebase não está configurado', () => {
  assert.deepEqual(healthStatus({}), { ok: true, firebaseConfigured: false });
});

test('JSON inválido conta como não configurado', () => {
  assert.equal(healthStatus({ FIREBASE_SERVICE_ACCOUNT: '{incompleto' }).firebaseConfigured, false);
});

test('JSON sem a chave privada conta como não configurado', () => {
  const env = { FIREBASE_SERVICE_ACCOUNT: JSON.stringify({ client_email: 'a@b.c' }) };
  assert.equal(healthStatus(env).firebaseConfigured, false);
});

test('JSON completo conta como configurado', () => {
  const env = {
    FIREBASE_SERVICE_ACCOUNT: JSON.stringify({ client_email: 'a@b.c', private_key: 'x' }),
  };
  assert.equal(healthStatus(env).firebaseConfigured, true);
});
