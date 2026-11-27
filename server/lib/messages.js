// Lógica pura das notificações (sem dependências do Firebase), para ser testável.

/** Formata uma data (Timestamp do Firestore ou Date) à hora de Lisboa. */
function formatPickup(value) {
  if (!value) return null;
  const date = typeof value.toDate === 'function' ? value.toDate() : value;
  return date.toLocaleString('pt-PT', {
    timeZone: 'Europe/Lisbon',
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

/**
 * Notificação correspondente ao ESTADO ATUAL de um pedido de adoção.
 * Devolve { uid, title, body, route } (uid = quem recebe) ou null.
 */
function notificationForRequestState(request, requestId) {
  const route = `/adoption/${requestId}`;
  const animal = request.animalName;

  switch (request.status) {
    case 'pending':
      return {
        uid: request.organizationId,
        title: 'Novo pedido de adoção',
        body: `Recebeste um pedido para ${animal}.`,
        route,
      };
    case 'approved': {
      const when = formatPickup(request.pickupDate);
      return {
        uid: request.adopterId,
        title: 'Pedido aprovado',
        body: `O teu pedido para ${animal} foi aprovado.` + (when ? ` Recolha: ${when}.` : ''),
        route,
      };
    }
    case 'rejected': {
      const reason = request.organizationResponse;
      return {
        uid: request.adopterId,
        title: 'Pedido rejeitado',
        body: `O teu pedido para ${animal} foi rejeitado.` + (reason ? ` Motivo: ${reason}` : ''),
        route,
      };
    }
    case 'completed':
      return {
        uid: request.adopterId,
        title: 'Adoção concluída',
        body: `Parabéns! A adoção de ${animal} foi concluída.`,
        route,
      };
    case 'cancelled':
      return {
        uid: request.organizationId,
        title: 'Pedido cancelado',
        body: `O pedido para ${animal} foi cancelado pelo adotante.`,
        route,
      };
    default:
      return null;
  }
}

const AUDIENCES = ['all', 'adopter', 'organization', 'admin'];

function isAudience(value) {
  return AUDIENCES.includes(value);
}

/** Valida e limpa os dados de uma notificação do administrador. */
function validateBroadcast(input) {
  const title = typeof input?.title === 'string' ? input.title.trim() : '';
  const message = typeof input?.message === 'string' ? input.message.trim() : '';
  const audience = input?.audience;

  if (title.length < 1 || title.length > 60) {
    return { ok: false, error: 'O título deve ter entre 1 e 60 caracteres' };
  }
  if (message.length < 1 || message.length > 240) {
    return { ok: false, error: 'A mensagem deve ter entre 1 e 240 caracteres' };
  }
  if (!isAudience(audience)) {
    return { ok: false, error: 'Destinatários inválidos' };
  }
  return { ok: true, value: { title, message, audience } };
}

/** Divide uma lista em blocos (o FCM aceita no máximo 500 tokens por envio). */
function chunk(items, size) {
  const parts = [];
  for (let i = 0; i < items.length; i += size) parts.push(items.slice(i, i + size));
  return parts;
}

module.exports = {
  formatPickup,
  notificationForRequestState,
  isAudience,
  validateBroadcast,
  chunk,
};
