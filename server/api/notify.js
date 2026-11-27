const { verifyToken, store, push } = require('../lib/firebase');
const { handleRequestNotification } = require('../lib/handlers');

// POST /api/notify   { "requestId": "..." }
// Cabeçalho: Authorization: Bearer <token de sessão do Firebase>
module.exports = async (req, res) => {
  if (req.method !== 'POST') return res.status(405).json({ error: 'Método não permitido' });

  const uid = await verifyToken(req);
  if (!uid) return res.status(401).json({ error: 'Não autenticado' });

  const requestId = req.body && req.body.requestId;
  if (typeof requestId !== 'string' || requestId.length === 0) {
    return res.status(400).json({ error: 'requestId em falta' });
  }

  try {
    const out = await handleRequestNotification({ uid, requestId, store, push });
    return res.status(out.status).json(out.body);
  } catch (err) {
    console.error('notify falhou', err);
    return res.status(500).json({ error: 'Erro interno' });
  }
};
