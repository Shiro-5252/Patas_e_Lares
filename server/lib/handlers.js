// Lógica dos pontos de acesso (endpoints), sem depender do Firebase: o acesso
// aos dados (`store`) e o envio (`push`) são injetados, o que permite testá-la.

const { notificationForRequestState, validateBroadcast, chunk } = require('./messages');

/**
 * Notifica sobre o estado atual de um pedido de adoção.
 * - Só quem faz parte do pedido (adotante ou organização) ou o admin pode pedir.
 * - É idempotente: `lastNotified` guarda o último estado já notificado, por
 *   isso chamadas repetidas não geram notificações duplicadas.
 */
async function handleRequestNotification({ uid, requestId, store, push }) {
  const request = await store.getRequest(requestId);
  if (!request) return { status: 404, body: { error: 'Pedido não encontrado' } };

  const related = uid === request.adopterId || uid === request.organizationId;
  if (!related && (await store.getUserRole(uid)) !== 'admin') {
    return { status: 403, body: { error: 'Sem permissão' } };
  }

  if (request.lastNotified === request.status) {
    return { status: 200, body: { sent: false, reason: 'already-notified' } };
  }

  const notification = notificationForRequestState(request, requestId);
  if (!notification) {
    await store.markNotified(requestId, request.status);
    return { status: 200, body: { sent: false, reason: 'nothing-to-send' } };
  }

  // Caixa de entrada da app: guarda-se sempre, mesmo que o destinatário não
  // tenha token. O id é fixo (pedido + estado), por isso não há duplicados.
  await store.saveNotification({
    id: `${requestId}_${request.status}`,
    userId: notification.uid,
    title: notification.title,
    body: notification.body,
    route: notification.route,
    type: 'request',
  });

  const token = await store.getFcmToken(notification.uid);
  if (!token) {
    await store.markNotified(requestId, request.status);
    return { status: 200, body: { sent: false, reason: 'no-token' } };
  }

  try {
    await push.send({
      token,
      title: notification.title,
      body: notification.body,
      route: notification.route,
    });
  } catch (err) {
    if (push.isInvalidToken(err)) {
      await store.clearFcmToken(notification.uid);
      await store.markNotified(requestId, request.status);
      return { status: 200, body: { sent: false, reason: 'invalid-token' } };
    }
    throw err; // não marca: uma nova chamada pode voltar a tentar
  }

  await store.markNotified(requestId, request.status);
  return { status: 200, body: { sent: true } };
}

/** Notificação enviada pelo administrador a todos ou a um perfil. */
async function handleBroadcast({ uid, input, store, push }) {
  if ((await store.getUserRole(uid)) !== 'admin') {
    return { status: 403, body: { error: 'Só o administrador pode enviar avisos' } };
  }

  const checked = validateBroadcast(input);
  if (!checked.ok) return { status: 400, body: { error: checked.error } };
  const { title, message, audience } = checked.value;

  // Destinatários (sem contas bloqueadas): todos recebem a notificação na caixa
  // de entrada da app; só quem tem token recebe também a notificação push.
  const recipients = await store.getRecipients(audience);
  await store.saveNotifications(
    recipients.map((r) => ({
      userId: r.uid,
      title,
      body: message,
      route: '/home',
      type: 'broadcast',
    })),
  );

  const tokens = recipients.map((r) => r.token).filter((t) => typeof t === 'string' && t.length > 0);
  let sent = 0;
  let failed = 0;
  for (const part of chunk(tokens, 500)) {
    const result = await push.sendMulticast({ tokens: part, title, body: message, route: '/home' });
    sent += result.successCount;
    failed += result.failureCount;
  }

  await store.saveBroadcast({
    title,
    message,
    audience,
    createdBy: uid,
    status: 'sent',
    sentCount: sent,
    failureCount: failed,
  });
  return { status: 200, body: { sent, failed } };
}

module.exports = { handleRequestNotification, handleBroadcast };
