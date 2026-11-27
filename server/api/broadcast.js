const { verifyToken, store, push } = require('../lib/firebase');
const { handleBroadcast } = require('../lib/handlers');

// POST /api/broadcast   { "title": "...", "message": "...", "audience": "all|adopter|organization|admin" }
// Cabeçalho: Authorization: Bearer <token de sessão do Firebase> (só administradores)
module.exports = async (req, res) => {
  if (req.method !== 'POST') return res.status(405).json({ error: 'Método não permitido' });

  const uid = await verifyToken(req);
  if (!uid) return res.status(401).json({ error: 'Não autenticado' });

  try {
    const out = await handleBroadcast({ uid, input: req.body, store, push });
    return res.status(out.status).json(out.body);
  } catch (err) {
    console.error('broadcast falhou', err);
    return res.status(500).json({ error: 'Erro interno' });
  }
};
