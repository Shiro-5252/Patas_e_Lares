# Utilização de IA

Documento exigido pelo enunciado de Programação para Mobilidade. Regista **que ferramenta** foi usada, **para quê** e **em que partes do código**. A IA é um apoio: cada elemento do grupo tem de conseguir explicar o código na defesa.

**Grupo:**   André Costa, Nº124610; João Neves, Nº130787; Rodrigo Lopes, Nº130790

## Ferramentas usadas

| Ferramenta | Utilizadores |
|---|---|
| Claude (Anthropic) | Grupo todo|

## Registo

| Data | Ferramenta | Quem | Para quê | Onde (ficheiros / partes do código) | Revisto e testado por |
|---|---|---|---|---|---|
| 13/11/2026 | Claude | Todos em conjunto | Planeamento do projeto: ordem de trabalho, divisão por elementos, requisitos do enunciado | Sem código | - |
| 13/11/2026 | Claude | André Costa | Estrutura do router (go_router), proteção de rotas por autenticação e perfil, providers de sessão | `lib/core/router/`, `lib/features/auth/auth_providers.dart`, `lib/main.dart` | Restantes membros |
| 13/11/2026 | Claude | André Costa | Regras de segurança do Firestore | `firestore.rules` | Restantes membros |
| 13/11/2026 | Claude | João Neves | Modelos de dados em Dart (`fromMap`/`toMap`, enums) | `lib/data/models/`, `lib/core/utils/converters.dart` | Restantes membros|
| 13/11/2026 | Claude | Rodrigo Lopes | Autenticação: repositório, ecrãs de login, registo, recuperação de password, conta bloqueada, perfil mínimo, validadores | `lib/data/repositories/auth_repository.dart`, `lib/features/auth/`, `lib/features/profile/`, `lib/core/utils/validators.dart` | Restantes membros |
| 14/11/2026 | Claude | André Costa | Funcionalidade de animais: repositório, providers, filtros e pesquisa, feed, explorar, detalhe, formulário | `lib/data/repositories/animal_repository.dart`, `lib/features/animals/`, `lib/features/shared/async_views.dart`, `lib/core/utils/formatters.dart` | Restantes membros |
| 13–14/11/2026 | Claude | João Neves | Testes unitários e de widget | `test/` | Restantes membros |
| 13–14/11/2026 | Claude | Todos | Ajuda na configuração do ambiente (Flutter, Firebase CLI, FlutterFire, Gradle/NDK, problemas com acentos no caminho do projeto, Git no Android Studio) | Sem código no repositório | - |
| 14/11/2026 | Claude | João Neves | Rascunho deste documento e do README | `README.md`, `UTILIZACAO_IA.md` | Restantes membros |
| 16/11/2026 | Claude | Rodrigo Lopes | Pedidos de adoção: repositório, lógica da decisão (estado do animal), providers, formulário, lista e detalhe com as ações da organização, e rotas | `lib/data/adoption_logic.dart`, `lib/data/repositories/adoption_repository.dart`, `lib/features/adoptions/`, `lib/features/auth/user_providers.dart`, `lib/core/router/app_router.dart`, `lib/core/utils/formatters.dart` | Restantes membros |
| 16/11/2026 | Claude | Rodrigo Lopes| Testes dos pedidos de adoção | `test/adoptions_test.dart` | Restantes membros |
| 16/11/2026 | Claude | André Costa | Correção de avisos do `flutter analyze` (uso do BuildContext depois de `await` e elemento null-aware) | `lib/features/adoptions/adoption_detail_screen.dart`, `lib/features/adoptions/widgets/adoption_widgets.dart` | Restantes membros |
| 16/11/2026 | Claude | André Costa | Remoção da faixa de debug (`debugShowCheckedModeBanner`) | `lib/main.dart` | Restantes membros |
| 16/11/2026 | Claude | Rodrigo Lopes | Relatório de estado em Word: o que está feito, o que falta e explicação das partes da app | `Patas_e_Lares_Relatorio_Checkpoint.docx` (documento, não código) | Restantes membros |
| 16/11/2026 | Claude | João Neves | Atualização do README e deste registo com a funcionalidade de pedidos de adoção | `README.md`, `UTILIZACAO_IA.md` |Restantes membros |
| 25/11/2026 | Claude | João Neves | Perfil público da organização e edição de perfil (descrição, contactos, local de recolha, horário), com regras do Firestore para o novo campo | `lib/features/organizations/`, `lib/features/profile/`, `lib/data/repositories/user_repository.dart`, `lib/data/models/app_user.dart`, `firestore.rules` | Restantes membros |
| 25/11/2026 | Claude | André Costa | Definições: tema claro/escuro/sistema e preferência de notificações | `lib/core/settings/`, `lib/features/settings/`, `lib/main.dart` | Restantes membros |
| 25/11/2026 | Claude | André Costa | Painel de administração: indicadores e gestão de utilizadores (alterar perfil, bloquear/desbloquear) | `lib/features/admin/admin_dashboard_screen.dart`, `lib/data/repositories/admin_repository.dart`, `lib/data/models/admin_stats.dart` | Restantes membros |
| 26/11/2026 | Claude | Rodrigo Lopes | Ecrã 14: moderação de animais e pedidos e envio de notificações do administrador | `lib/features/admin/admin_content_screen.dart`, `lib/data/models/broadcast.dart` | Restantes membros |
| 26/11/2026 | Claude | Rodrigo Lopes | Notificações push (FCM): registo do token, receção com a app aberta e abertura do ecrã certo ao tocar | `lib/core/notifications/` | Restantes membros |
| 26/11/2026 | Claude | André Costa | Pesquisa e comparação de serviços gratuitos para fotografias e notificações (planos e limites do Firebase, Cloudinary, Vercel e Render) | Sem código | — |
| 27/11/2026 | Claude | André Costa | Fotografias com câmara/galeria: primeiro com Firebase Storage, depois substituído por Cloudinary (sem cartão) | `lib/data/repositories/image_repository.dart`, `lib/features/shared/photo_picker.dart`, `lib/features/animals/animal_form_screen.dart`, `lib/features/profile/profile_edit_screen.dart`, `lib/core/config/app_config.dart` | Restantes membros |
| 27/11/2026 | Claude | João Neves | Servidor de notificações em Node para a Vercel (validação do token de sessão, idempotência) e cliente na app | `server/`, `lib/data/services/notify_service.dart` |Restantes membros |
| 27/11/2026 | Claude | João Neves | Ajuda a corrigir erros do `flutter analyze` e a sincronizar os ficheiros do projeto | Vários ficheiros em `lib/` | - |
| 28/11/2026 | Claude | Rodrigo Lopes | Navegação por perfil: admin entra no painel; organização entra nos pedidos e tem “Novo animal” na barra; sem “Início” para ambos | `lib/core/router/`, `lib/features/profile/profile_screen.dart`, `lib/features/animals/` | Restantes membros |
| 28/11/2026 | Claude | André Costa | Paginação (10 por página) e registo da organização com descrição, local e horário por dia da semana | `lib/core/utils/pagination.dart`, `lib/data/models/weekly_schedule.dart`, `lib/features/shared/schedule_field.dart`, `lib/features/auth/register_screen.dart` |Restantes membros |
| 28/11/2026 | Claude | João Neves | Teste de ligação ao servidor de notificações (diagnóstico do que falta configurar) | `lib/data/services/notify_service.dart`, `server/api/health.js`, `lib/features/admin/admin_content_screen.dart` | Restantes membros |
| 29/11/2026 | Claude | João Neves | Caixa de notificações (sino no Perfil e na página inicial) e guardar as notificações no servidor | `lib/features/notifications/`, `lib/data/models/app_notification.dart`, `server/lib/`, `firestore.rules` | Restantes membros |
| 29/11/2026 | Claude | Rodrigo Lopes | Supressão dos avisos de funções obsoletas do `firebase_messaging` no `flutter analyze` | `lib/core/notifications/push_service.dart` | Restantes membros |
| 25–29/11/2026 | Claude | Rodrigo Lopes | Testes automáticos novos (navegação, horário, paginação, caixa de notificações, servidor) | `test/`, `server/test/` | Restantes membros |
| 29/11/2026 | Claude | André Costa | Atualização do README, deste registo e do relatório em Word com tudo o que foi feito desde os pedidos de adoção | `README.md`, `UTILIZACAO_IA.md`, relatório `.docx` | Restantes membros |
| 03/12/2026 | Claude | André Costa | Notificação do sistema quando chega algo novo com a app aberta (`flutter_local_notifications`), a partir da caixa de entrada | `lib/core/notifications/local_notification_service.dart`, `lib/features/notifications/inbox_alerts.dart`, `lib/main.dart` | Restantes membros |
| 05/12/2026 | Claude | André Costa | Ajuda a resolver o erro de compilação do Android (`compileSdk 37`) | Ficheiros Gradle em `android/` (configuração) | — |
| 06/12/2026 | Claude | André Costa | Paginação com cursores no Firestore (10 de cada vez) no feed e no perfil da organização, com índices compostos | `lib/data/repositories/animal_repository.dart`, `lib/features/animals/`, `lib/features/organizations/`, `lib/core/utils/pagination.dart`, `firestore.indexes.json` | Restantes membros |
| 07/12/2026 | Claude | Rodrigo Lopes | Atualização do README e do relatório em Word com a paginação por cursores e as notificações do sistema | `README.md`, `UTILIZACAO_IA.md`, relatório `.docx` | Restantes membros |

## Como usámos a IA

A ferramenta **Claude (Anthropic)** foi utilizada como apoio ao longo do desenvolvimento para estruturar a arquitetura em camadas da aplicação, gerar esboços iniciais de modelos de dados, repositórios, regras de segurança (`firestore.rules`), testes automatizados e apoiar na resolução de erros de compilação e *lint* (`flutter analyze`). Todo o código sugerido foi revisto, adaptado e integrado manualmente pelo grupo, nomeadamente ajustando o armazenamento de imagens para Cloudinary e o serviço de notificações em Node.js/Vercel de forma a manter todos os serviços gratuitos, refinando a lógica de paginação com cursores e corrigindo avisos de contexto assíncrono. Cada funcionalidade gerada foi validada através de testes unitários/widget (`flutter test`), execução em dispositivo/emulador Android e verificação direta na consola do Firebase, garantindo que todos os elementos do grupo compreendem integralmente o código implementado.
