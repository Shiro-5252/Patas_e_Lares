# Servidor de notificações (Vercel)

Duas funções serverless em Node que enviam notificações push (FCM) com o Firebase
Admin SDK. Substituem as Cloud Functions, para não ser preciso o plano pago do Firebase.

| Endpoint | Quem chama | O que faz |
|---|---|---|
| `POST /api/notify` | A app, depois de criar/decidir/cancelar um pedido | Avisa o adotante ou a organização sobre o estado do pedido |
| `POST /api/broadcast` | O ecrã de administração | Envia um aviso a todos ou a um perfil e guarda-o no histórico |

Ambos exigem o token de sessão do Firebase (`Authorization: Bearer ...`).

## Publicar (gratuito, plano Hobby da Vercel)
1. Em https://vercel.com, entrar com o GitHub e **Add New → Project** → escolher o repositório.
2. Em **Root Directory** escolher `server`.
3. Em **Environment Variables** criar `FIREBASE_SERVICE_ACCOUNT` com o **conteúdo completo** do ficheiro JSON da
   service account (Firebase → Definições do projeto → Contas de serviço → Gerar nova chave privada).
   **Nunca** pôr este ficheiro no repositório.
4. **Deploy**. O endereço fica `https://<projeto>.vercel.app`; copiá-lo para `lib/core/config/app_config.dart`.

## Testes
```
cd server
npm test
```
