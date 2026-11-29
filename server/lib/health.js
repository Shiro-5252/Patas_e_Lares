// Estado do servidor, para a app testar a ligação sem precisar de sessão.
function healthStatus(env) {
  let firebaseConfigured = false;
  try {
    const raw = env.FIREBASE_SERVICE_ACCOUNT;
    if (raw) {
      const parsed = JSON.parse(raw);
      firebaseConfigured = Boolean(parsed.private_key && parsed.client_email);
    }
  } catch {
    firebaseConfigured = false;
  }
  return { ok: true, firebaseConfigured };
}

module.exports = { healthStatus };
