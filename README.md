# Patas & Lares

Aplicação móvel em Flutter que combina uma **rede social comunitária** com um **marketplace solidário de adoção responsável de animais**. As organizações publicam fichas e fotografias dos animais; os adotantes exploram o catálogo, contactam as organizações e submetem pedidos formais de adoção; o administrador modera a plataforma.

Projeto da unidade curricular **Programação para Mobilidade** (Iscte Sintra, 2026) — **Vertente A: Aplicação**.

**Grupo:**  André Costa, Nº124610; João Neves, Nº130787;  Rodrigo Lopes, Nº130790.

---

## 1. Perfis de utilizador

| Perfil | Ecrã inicial | Barra inferior | O que pode fazer |
|---|---|---|---|
| **Adotante** | Início (feed) | Início · Explorar · Pedidos · Perfil | Ver o feed e o catálogo, pesquisar e filtrar animais, ver o perfil das organizações, criar/editar/cancelar pedidos de adoção, consultar a data e o local de recolha, receber notificações. |
| **Organização** | Pedidos recebidos | Pedidos · Novo animal · Explorar · Perfil | Gerir o perfil público (descrição, contactos, local de recolha, horário por dia), criar/editar/eliminar fichas de animais com fotografias, aprovar/rejeitar/concluir pedidos de adoção, receber notificações. |
| **Administrador** | Painel de administração | Administração · Explorar · Pedidos · Perfil | Indicadores da plataforma, gerir utilizadores (alterar perfil, bloquear/desbloquear), moderar animais e pedidos, enviar notificações a todos ou a um perfil. |

> O primeiro administrador é criado manualmente (ver secção 3).

## 2. Funcionalidades implementadas

- **Contas:** registo (com escolha Adotante/Organização; as organizações indicam descrição, local de recolha e horário de atendimento por dia da semana), login, logout e recuperação de password (Firebase Authentication).
- **Navegação** declarativa com `go_router`, proteção de rotas por sessão e por perfil, e barra inferior diferente para cada perfil.
- **Animais:** feed e catálogo em tempo real (no feed e no perfil da organização lêem-se do Firestore só 10 animais de cada vez, com paginação por cursores), pesquisa de texto, filtros (espécie, porte, disponibilidade) e ordenação, detalhe com galeria de fotografias, criação/edição/eliminação com até 5 fotografias (câmara ou galeria).
- **Pedidos de adoção:** o adotante cria, edita (enquanto pendente) e cancela; a organização aprova (com data e hora de recolha), rejeita ou conclui; o estado do animal acompanha a decisão.
- **Perfil público da organização** (descrição, contactos, local, horário por dia, animais) e **edição de perfil** com fotografia.
- **Definições:** tema claro, escuro ou do sistema; preferência de notificações; conta; licenças.
- **Administração:** 6 indicadores, lista de utilizadores com pesquisa e filtros, alterar perfil, bloquear/desbloquear, moderação de animais e pedidos, e envio de notificações.
- **Notificações:** push (FCM) automáticas sobre os pedidos e avisos do administrador; **caixa de notificações** com sino (número por ler) no Perfil e na página inicial dos adotantes; e **notificação do sistema** (aviso no topo do ecrã) quando chega algo novo com a app aberta.
- **Robustez:** formulários validados, estados de carregamento/vazio/erro, pull-to-refresh, erros de rede e de permissão em mensagens claras.

## 3. Instalação e configuração

Todos os serviços usados têm **plano gratuito e não exigem cartão** (Firebase Spark, Cloudinary e Vercel Hobby).

### Pré-requisitos
- Flutter SDK (canal stable) e Android Studio com o plugin Flutter.
- Node.js 22 (só para correr os testes do servidor em local).
- **Windows:** ativar o *Modo de programador* e guardar o projeto numa pasta **sem acentos** (por exemplo `C:\dev`).

### Passos
1. Clonar o repositório e instalar dependências:
   ```
   git clone <URL-do-repositório>
   cd patas-e-lares
   flutter pub get
   ```
2. **Firebase** (https://console.firebase.google.com):
   - Criar um projeto e ativar **Authentication → E-mail/palavra-passe**.
   - Criar a base de dados **Firestore** (modo de produção) e publicar o conteúdo de `firestore.rules` no separador **Regras**.
   - Criar os **índices compostos** da paginação: `firebase deploy --only firestore:indexes` (usa `firestore.indexes.json`) e esperar que fiquem “Ativados” em Firestore → Índices. Em alternativa, abrir o link que o erro “The query requires an index” mostra no log da app.
   - Gerar a configuração: `dart pub global run flutterfire_cli:flutterfire configure` (escolher Android). Isto cria `lib/firebase_options.dart`.
3. **Cloudinary** (fotografias, https://cloudinary.com): criar conta gratuita; copiar o **Cloud name**; em *Settings → Upload → Upload presets* criar um preset com **Signing mode: Unsigned**.
4. **Servidor de notificações** (Vercel, https://vercel.com): importar o repositório, escolher **Root Directory: `server`** e criar a variável de ambiente `FIREBASE_SERVICE_ACCOUNT` com o conteúdo do ficheiro JSON da service account (Firebase → Definições do projeto → Contas de serviço → Gerar nova chave privada). **Esse ficheiro nunca vai para o repositório.** Ver `server/README.md`.
5. Preencher `lib/core/config/app_config.dart` com o nome da conta do Cloudinary, o nome do preset e o endereço do servidor (`https://<projeto>.vercel.app`). Estes valores não são segredos.
6. Em `android/app/src/main/AndroidManifest.xml`, confirmar as permissões `INTERNET` e `POST_NOTIFICATIONS`.
7. Criar o **primeiro administrador**: registar uma conta na app e, na consola do Firestore, alterar o campo `role` do documento `users/{uid}` para `admin`.
8. Executar: `flutter run` (dispositivo Android físico ou emulador).
9. Testar a ligação ao servidor: entrar como admin → Administração → Moderar conteúdo → Notificações → **Testar ligação ao servidor**.

### Configuração do Android (Gradle)
- Em `android/app/build.gradle.kts`: `compileSdk = 37` e, em `compileOptions`, `isCoreLibraryDesugaringEnabled = true`; no fim do ficheiro, `dependencies { coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4") }` (exigido pelo `flutter_local_notifications`).
- Em `android/build.gradle.kts` (raiz da pasta `android`), antes do bloco `evaluationDependsOn(":app")`, forçar o `compileSdk = 37` nos plugins (o `jni`, usado pelo `shared_preferences`, exige a API 37):
  ```kotlin
  subprojects {
      afterEvaluate {
          val android = extensions.findByName("android")
          if (android is com.android.build.api.dsl.LibraryExtension) {
              android.compileSdk = 37
          }
      }
  }
  ```
- Instalar a **Android API 37** no SDK Manager.
- Criar `android/app/src/main/res/raw/keep.xml` com `tools:keep="@mipmap/ic_launcher"`, para o ícone das notificações não ser retirado no APK de release.

### Testes
```
flutter analyze
flutter test
cd server && npm test
```

### APK de release
```
flutter build apk --release
```
O ficheiro fica em `build/app/outputs/flutter-apk/app-release.apk`.

## 4. Contas de teste

| Perfil | Email | Password |
|---|---|---|
| Administrador | _[preencher]_ | _[preencher]_ |
| Organização | _[preencher]_ | _[preencher]_ |
| Adotante | _[preencher]_ | _[preencher]_ |

_[As contas devem ter dados de exemplo já carregados.]_

## 5. Arquitetura

Organização em camadas, com separação entre interface, lógica de estado e acesso a dados:

```
UI (screens/widgets)  ->  Providers (Riverpod)  ->  Repositórios / serviços  ->  Firebase · Cloudinary · Servidor
```

```
lib/
├── main.dart
├── firebase_options.dart           (gerado pelo FlutterFire CLI)
├── core/
│   ├── config/                     app_config.dart (Cloudinary e servidor)
│   ├── notifications/              push_service.dart (FCM), notificações do sistema, rota das notificações
│   ├── router/                     go_router, proteção de rotas, barra inferior por perfil
│   ├── settings/                   tema e preferência de notificações
│   └── utils/                      validadores, formatação, paginação, imagens, HTTP
├── data/
│   ├── adoption_logic.dart         regras puras dos pedidos
│   ├── models/                     AppUser, Animal, AdoptionRequest, Interaction, Broadcast,
│   │                               AppNotification, AdminStats, WeeklySchedule, AnimalPage
│   ├── repositories/               Auth, Animal, Adoption, User, Admin, Image, Notification
│   └── services/                   notify_service.dart (servidor de notificações)
└── features/
    ├── auth/                       login, registo, recuperação, conta bloqueada, providers
    ├── animals/                    feed, explorar, detalhe, formulário, filtros, providers
    ├── adoptions/                  pedido, lista, detalhe e decisão da organização
    ├── organizations/              perfil público da organização
    ├── profile/                    perfil e edição de perfil
    ├── settings/                   definições
    ├── admin/                      painel, utilizadores, moderação, notificações
    ├── notifications/              caixa de notificações e sino
    └── shared/                     widgets partilhados (estados, paginação, horário, fotografias)
server/                             servidor de notificações (Node, funções serverless da Vercel)
test/                               testes unitários e de widget
firestore.rules                     regras de segurança do Firestore
firestore.indexes.json              índices compostos do Firestore (paginação)
```

### Gestão de estado: Riverpod
Escolhemos **Riverpod** e usamo-lo em todo o projeto porque: (1) os `StreamProvider` encaixam diretamente nos streams do Firestore (tempo real); (2) os providers não dependem do `BuildContext`, o que facilita testar e reutilizar lógica; (3) o `go_router` consegue reagir a mudanças de sessão e de perfil através dos providers.

### Modelo de dados (Firestore)
- `users` — perfil, papel (`adopter` | `organization` | `admin`), bloqueio, token FCM, foto, morada e `openingHours` (mapa por dia da semana, por exemplo `{"mon": "09:00-18:00"}`).
- `animals` — fichas dos animais (organização, espécie, porte, idade em meses, estado, URLs das fotografias).
- `adoption_requests` — pedidos de adoção (animal, adotante, organização, estado, data de recolha; `lastNotified` é escrito só pelo servidor).
- `interactions` — comentários e mensagens (campo `targetType` acrescentado à proposta inicial).
- `notifications` — caixa de entrada de cada utilizador (escrita pelo servidor; cada utilizador lê, marca como lida e apaga as suas).
- `broadcasts` — histórico dos avisos do administrador (escrito pelo servidor).

### Segurança (RC3)
As permissões são aplicadas no servidor, em `firestore.rules`: o utilizador só edita os seus campos de perfil (nunca `role` nem `isBlocked`), só a organização dona (ou o admin) altera um animal, o adotante só gere os seus pedidos, a organização só altera o estado e a resposta dos pedidos que recebe, e cada utilizador só vê as suas notificações. O servidor de notificações valida o token de sessão do Firebase de cada pedido e confirma que quem chama faz parte do pedido (ou é administrador). As proteções de rota na app melhoram a experiência, mas não são a segurança.

### Fluxo dos pedidos de adoção
1. O adotante abre um animal **disponível**, toca em “Adotar” e envia o pedido (estado `pending`). Não pode ter dois pedidos ativos para o mesmo animal.
2. Enquanto está pendente, o adotante pode editar ou cancelar o pedido.
3. A organização **aprova** (indicando data e hora de recolha; o animal passa a `reserved`) ou **rejeita** (com motivo).
4. Depois de aprovado, a organização pode **concluir** a adoção (o animal passa a `adopted`) ou **anular** a aprovação (o animal volta a `available`). O pedido e o animal são atualizados no mesmo batch do Firestore.
5. Cada mudança de estado gera uma notificação para o outro lado (push e caixa de notificações).

Limitação conhecida: se o adotante cancelar um pedido já aprovado, o animal continua `reserved` até a organização o voltar a pôr disponível (as regras não permitem ao adotante alterar o animal).

### Fotografias
A app carrega as imagens diretamente para o **Cloudinary** (preset não assinado), depois de as redimensionar a 1600 px com qualidade 80, e guarda os URLs no Firestore. Cada animal tem até 5 fotografias (câmara ou galeria, recurso nativo RC10). O Cloudinary não deixa apagar imagens sem a chave secreta, por isso as removidas deixam de aparecer na app mas ficam na conta.

### Paginação com cursores
No **Início** (feed dos adotantes) e no **perfil público da organização** lêem-se do Firestore só **10 animais de cada vez**, em vez de carregar tudo:
- Cada página é uma consulta `limit(10)` ordenada por data de criação (do mais recente para o mais antigo), só com os animais disponíveis ou reservados.
- Para a página seguinte usa-se `startAfter` com a data do último animal da página atual. A app guarda os cursores das páginas já vistas (`PageCursors`) para poder voltar atrás.
- O número de páginas vem de uma consulta `count()`, que conta sem descarregar documentos. Os contadores “disponíveis” e “adotados” do perfil da organização também.
- Cada página continua em tempo real.
- Exige dois **índices compostos** (`firestore.indexes.json`): `status + createdAt` (feed) e `organizationId + status + createdAt` (perfil da organização).
- O **Explorar** e a moderação do administrador continuam a ler os 100 animais mais recentes, porque a pesquisa de texto e os filtros são feitos no telemóvel (o Firestore não tem pesquisa de texto).

### Notificações push (RC6)
- A app regista o token do dispositivo (FCM) em `users/{uid}.fcmToken` quando há sessão e a preferência está ativa, e apaga-o ao terminar sessão ou ao desligar as notificações.
- **(a) Automáticas:** depois de criar, aprovar, rejeitar, concluir ou cancelar um pedido, a app chama `POST /api/notify` no servidor, que avisa a pessoa certa. É idempotente (`lastNotified`).
- **(b) Do administrador:** o ecrã de administração chama `POST /api/broadcast`; o servidor envia a todos ou a um perfil e guarda o histórico.
- Ao tocar numa notificação abre-se o ecrã relevante (por exemplo, o pedido). Com a app aberta aparece um aviso com o botão “Abrir”.
- O servidor guarda ainda cada notificação na coleção `notifications`, que alimenta a caixa de notificações (sino).
- **Com a app aberta** o FCM não mostra a notificação do sistema; por isso, quando chega uma notificação nova à caixa de entrada (por ler e recente), a app mostra-a como notificação do sistema (`flutter_local_notifications`). Em segundo plano ou fechada é o FCM que a mostra, sem duplicados.

## 6. Packages utilizados

| Package | Para quê |
|---|---|
| `firebase_core`, `firebase_auth`, `cloud_firestore` | Backend (autenticação e base de dados) |
| `firebase_messaging` | Notificações push (FCM) |
| `flutter_local_notifications` | Notificação do sistema quando chega algo novo com a app aberta |
| `flutter_riverpod` | Gestão de estado |
| `go_router` | Navegação declarativa e proteção de rotas |
| `image_picker` | Câmara e galeria |
| `http` | Envio de imagens (Cloudinary) e chamadas ao servidor de notificações |
| `shared_preferences` | Tema e preferência de notificações |
| `flutter_test` | Testes unitários e de widget |

No servidor (`server/`): `firebase-admin`.

## 7. Serviços externos (todos gratuitos)

| Serviço | Para quê | Nota |
|---|---|---|
| Firebase (plano Spark) | Authentication, Firestore, FCM | Sem cartão |
| Cloudinary (plano gratuito) | Armazenamento e entrega das fotografias | Sem cartão |
| Vercel (plano Hobby) | Servidor de notificações (funções serverless) | Uso pessoal, não comercial |

## 8. Cumprimento dos requisitos

Estado: **Feito**, **Em curso**, **Por fazer**.

| ID | Requisito | Estado | Onde está implementado |
|---|---|---|---|
| RC1 | Autenticação (registo, login, logout, recuperação) | Feito | `lib/features/auth/`, `lib/data/repositories/auth_repository.dart` |
| RC2 | Perfis de utilizador (3 perfis) | Feito | `lib/data/models/app_user.dart`, `lib/core/router/` |
| RC3 | Permissões no servidor | Feito | `firestore.rules`, `server/lib/handlers.js` |
| RC4 | Painel de administração | Feito | `lib/features/admin/` |
| RC5 | Dados remotos (tempo real / pull-to-refresh) | Feito | `*_providers.dart` de animais, pedidos e notificações |
| RC6 | Notificações push (automática + do admin, abrem o ecrã) | Feito | `lib/core/notifications/`, `lib/data/services/notify_service.dart`, `server/` |
| RC7 | Navegação com proteção de rotas | Feito | `lib/core/router/app_router.dart` |
| RC8 | Gestão de estado (Riverpod) | Feito | `lib/features/**/*_providers.dart` |
| RC9 | Robustez (validação, estados, offline) | Em curso | `lib/core/utils/validators.dart`, `lib/features/shared/async_views.dart` (falta testar sem rede) |
| RC10 | Recurso nativo | Feito | Câmara/galeria: `lib/features/shared/photo_picker.dart` |
| RC11 | Testes (5 unitários + 2 de widget) | Feito | `test/` (mais de 110) e `server/test/` |
| RC12 | Repositório Git | Em curso | — |
| A1 | Pelo menos 12 ecrãs | Feito | `lib/features/` (14 previstos, mais notificações e conta bloqueada) |
| A2 | Pelo menos 3 perfis | Feito | `lib/data/models/app_user.dart` |
| A3 | CRUD de 2 entidades relacionadas | Feito | animais e pedidos de adoção (`animal_repository.dart`, `adoption_repository.dart`) |
| A4 | Pesquisa por texto e filtro/ordenação | Feito | `lib/features/animals/animal_filter.dart`, `explore_screen.dart` |
| A5 | Interação entre utilizadores | Feito | pedidos de adoção e notificações |
| A6 | Upload e apresentação de imagens | Feito | `lib/data/repositories/image_repository.dart`, formulário de animal e de perfil |

### Valorizações implementadas
- Modo claro/escuro e tema seguido pelo sistema.
- Caixa de notificações dentro da app, para além das notificações push.
- Testes automáticos de lógica pura, de widget e do servidor.

## 9. Screenshots

_[Adicionar capturas de ecrã: login, registo de organização, feed, explorar, detalhe, formulário com fotografias, pedidos, notificações, painel de administração, perfil público da organização, definições.]_

## 10. Utilização de IA

Toda a utilização de ferramentas de IA está registada em [`UTILIZACAO_IA.md`](UTILIZACAO_IA.md).

## 11. Código de terceiros

_[Indicar aqui a origem de qualquer código copiado ou adaptado (tutoriais, exemplos, outros projetos), tal como no comentário do respetivo ficheiro. Se não houver, escrever "Nenhum".]_

## 12. Créditos

_[Imagens e outros recursos, com licença.]_
