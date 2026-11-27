// Ligação ao Firebase (Admin SDK). A chave da service account vem da variável
// de ambiente FIREBASE_SERVICE_ACCOUNT (definida na Vercel), nunca do código.

const admin = require('firebase-admin');

function init() {
  if (!admin.apps.length) {
    const json = process.env.FIREBASE_SERVICE_ACCOUNT;
    if (!json) throw new Error('Falta a variável FIREBASE_SERVICE_ACCOUNT');
    admin.initializeApp({ credential: admin.credential.cert(JSON.parse(json)) });
  }
  return admin;
}

/** Valida o token de sessão do Firebase enviado pela app e devolve o uid. */
async function verifyToken(req) {
  const match = /^Bearer (.+)$/.exec(req.headers.authorization || '');
  if (!match) return null;
  try {
    const decoded = await init().auth().verifyIdToken(match[1]);
    return decoded.uid;
  } catch {
    return null;
  }
}

const INVALID_TOKEN_ERRORS = [
  'messaging/registration-token-not-registered',
  'messaging/invalid-registration-token',
];

const store = {
  async getUserRole(uid) {
    const snap = await init().firestore().doc(`users/${uid}`).get();
    return snap.exists ? snap.get('role') : null;
  },
  async getRequest(id) {
    const snap = await init().firestore().doc(`adoption_requests/${id}`).get();
    return snap.exists ? snap.data() : null;
  },
  async markNotified(id, status) {
    await init().firestore().doc(`adoption_requests/${id}`).update({ lastNotified: status });
  },
  async getFcmToken(uid) {
    const snap = await init().firestore().doc(`users/${uid}`).get();
    const token = snap.exists ? snap.get('fcmToken') : null;
    return typeof token === 'string' && token.length > 0 ? token : null;
  },
  async clearFcmToken(uid) {
    await init()
      .firestore()
      .doc(`users/${uid}`)
      .update({ fcmToken: admin.firestore.FieldValue.delete() });
  },
  /** Tokens dos utilizadores do perfil pedido (sem contas bloqueadas). */
  async getTokens(audience) {
    let query = init().firestore().collection('users');
    if (audience !== 'all') query = query.where('role', '==', audience);
    const users = await query.get();
    return users.docs
      .filter((d) => d.get('isBlocked') !== true)
      .map((d) => d.get('fcmToken'))
      .filter((t) => typeof t === 'string' && t.length > 0);
  },
  async saveBroadcast(data) {
    const FieldValue = admin.firestore.FieldValue;
    await init()
      .firestore()
      .collection('broadcasts')
      .add({ ...data, createdAt: FieldValue.serverTimestamp(), sentAt: FieldValue.serverTimestamp() });
  },
};

const push = {
  send({ token, title, body, route }) {
    return init().messaging().send({ token, notification: { title, body }, data: { route } });
  },
  sendMulticast({ tokens, title, body, route }) {
    return init()
      .messaging()
      .sendEachForMulticast({ tokens, notification: { title, body }, data: { route } });
  },
  isInvalidToken: (err) => INVALID_TOKEN_ERRORS.includes(err && err.code),
};

module.exports = { verifyToken, store, push };
