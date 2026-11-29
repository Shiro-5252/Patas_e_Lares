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
  /** Utilizadores do perfil pedido (sem contas bloqueadas) e o respetivo token, se houver. */
  async getRecipients(audience) {
    let query = init().firestore().collection('users');
    if (audience !== 'all') query = query.where('role', '==', audience);
    const users = await query.get();
    return users.docs
      .filter((d) => d.get('isBlocked') !== true)
      .map((d) => ({ uid: d.id, token: d.get('fcmToken') ?? null }));
  },
  /** Notificação na caixa de entrada de um utilizador (id fixo: não duplica). */
  async saveNotification(n) {
    const FieldValue = admin.firestore.FieldValue;
    try {
      await init()
        .firestore()
        .collection('notifications')
        .doc(n.id)
        .create({
          userId: n.userId,
          title: n.title,
          body: n.body,
          route: n.route,
          type: n.type,
          read: false,
          createdAt: FieldValue.serverTimestamp(),
        });
    } catch (err) {
      // Já existe (pedido repetido): não é um erro
      if (err.code !== 6 && !/ALREADY_EXISTS/.test(String(err))) throw err;
    }
  },
  /** Várias notificações de uma vez (avisos do administrador), em blocos de 500. */
  async saveNotifications(list) {
    const db = init().firestore();
    const FieldValue = admin.firestore.FieldValue;
    for (let i = 0; i < list.length; i += 500) {
      const batch = db.batch();
      for (const n of list.slice(i, i + 500)) {
        batch.set(db.collection('notifications').doc(), {
          userId: n.userId,
          title: n.title,
          body: n.body,
          route: n.route,
          type: n.type,
          read: false,
          createdAt: FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    }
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
