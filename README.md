# Patas & Lares

Aplicação móvel em Flutter que combina uma **rede social comunitária** com um **marketplace solidário de adoção responsável de animais**. As organizações publicam fichas e fotografias dos animais; os adotantes exploram o catálogo, seguem organizações, contactam os responsáveis e submetem pedidos formais de adoção.

Projeto da unidade curricular **Programação para Mobilidade** (Iscte Sintra, 2026) — **Vertente A: Aplicação**.

**Grupo:** _[Nome 1 (n.º)]_, _[Nome 2 (n.º)]_, _[Nome 3 (n.º)]_

---

## 1. Perfis de utilizador

| Perfil | O que pode fazer |
|---|---|
| **Adotante** | Ver o feed e o catálogo, pesquisar e filtrar animais, guardar favoritos, contactar organizações, criar/editar/cancelar pedidos de adoção, consultar a data e o local de recolha. |
| **Organização** | Gerir o perfil público, criar/editar/eliminar fichas de animais, receber e gerir pedidos de adoção (aprovar, rejeitar, responder, agendar a recolha). |
| **Administrador** | Painel exclusivo: listar utilizadores, alterar perfis, bloquear/desbloquear contas, moderar conteúdo, ver indicadores e enviar notificações push. |

> O primeiro administrador é criado manualmente (ver secção 3).

## 2. Funcionalidades já implementadas

- Registo (com escolha Adotante/Organização), login, logout e recuperação de password (Firebase Authentication).
- Navegação declarativa com `go_router` e proteção de rotas por estado de autenticação e por perfil.
- Feed em tempo real e catálogo com pesquisa de texto, filtros (espécie, porte, disponibilidade) e ordenação.
- CRUD de animais (criar, ver, editar, eliminar) com permissões verificadas no servidor.
- **Pedidos de adoção:** o adotante cria, edita (enquanto pendente) e cancela pedidos; a organização aprova (com data e hora de recolha), rejeita ou conclui; o estado do animal acompanha a decisão. O administrador pode eliminar pedidos inválidos.
- Lista de pedidos com filtro por estado (enviados pelo adotante, recebidos pela organização, todos para o administrador).
- Estados de carregamento, vazio e erro; pull-to-refresh.
- Regras de segurança do Firestore para as 4 coleções.

_[Atualizar esta lista à medida que o projeto avança.]_

## 3. Instalação e configuração

### Pré-requisitos
- Flutter SDK (canal stable) e Android Studio com o plugin Flutter.
- Um projeto Firebase (plano Spark chega).
- **Windows:** ativar o *Modo de programador* e guardar o projeto numa pasta **sem acentos** (por exemplo `C:\dev`).

### Passos
1. Clonar o repositório e instalar dependências:
   ```
   git clone <URL-do-repositório>
   cd patas-e-lares
   flutter pub get
   ```
2. Configurar o Firebase:
   - Criar um projeto em https://console.firebase.google.com
   - Ativar **Authentication → E-mail/palavra-passe**.
   - Criar a base de dados **Firestore** (modo de produção).
   - Publicar o conteúdo de `firestore.rules` no separador **Regras**.
   - Gerar a configuração: `dart pub global run flutterfire_cli:flutterfire configure` (escolher Android).
3. Criar o **primeiro administrador**: registar uma conta na app e, na consola do Firestore, alterar o campo `role` do documento `users/{uid}` para `admin`.
4. Executar: `flutter run` (dispositivo Android físico ou emulador).

### Testes
```
flutter analyze
flutter test
```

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
UI (screens/widgets)  ->  Providers (Riverpod)  ->  Repositories  ->  Firebase
```

```
lib/
├── main.dart
├── firebase_options.dart           (gerado pelo FlutterFire CLI)
├── core/
│   ├── router/                     go_router, proteção de rotas, barra de navegação
│   └── utils/                      validadores, conversores, formatação
├── data/
│   ├── adoption_logic.dart         regras puras dos pedidos (estado do animal, pedidos ativos)
│   ├── models/                     AppUser, Animal, AdoptionRequest, Interaction
│   └── repositories/               AuthRepository, AnimalRepository, AdoptionRepository
└── features/
    ├── auth/                       login, registo, recuperação, conta bloqueada, providers
    ├── animals/                    feed, explorar, detalhe, formulário, filtros, providers
    ├── adoptions/                  formulário de pedido, lista, detalhe e decisão da organização
    ├── profile/                    perfil do utilizador
    └── shared/                     widgets partilhados (carregamento, erro, vazio)
test/                               testes unitários e de widget
firestore.rules                     regras de segurança do Firestore
```

### Gestão de estado: Riverpod
Escolhemos **Riverpod** e usamo-lo em todo o projeto porque: (1) os `StreamProvider` encaixam diretamente nos streams do Firestore (tempo real); (2) os providers não dependem do `BuildContext`, o que facilita testar e reutilizar lógica; (3) o `go_router` consegue reagir a mudanças de sessão e de perfil através dos providers.

### Modelo de dados (Firestore)
- `users` — perfil, papel (`adopter` | `organization` | `admin`), bloqueio, token FCM, favoritos.
- `animals` — fichas dos animais (organização, espécie, porte, idade em meses, estado, imagens).
- `adoption_requests` — pedidos de adoção (animal, adotante, organização, estado, data de recolha).
- `interactions` — comentários e mensagens. Acrescentámos o campo `targetType` (`animal` | `request`) à proposta inicial para distinguir comentários públicos de conversas privadas nas regras de segurança.

### Segurança (RC3)
As permissões são aplicadas no servidor, em `firestore.rules`: o utilizador só edita os seus campos de perfil (nunca `role` nem `isBlocked`), só a organização dona (ou o admin) altera um animal, o adotante só gere os seus pedidos e a organização só altera o estado e a resposta dos pedidos que recebe. As proteções de rota na app melhoram a experiência, mas não são a segurança.

### Fluxo dos pedidos de adoção
1. O adotante abre um animal **disponível**, toca em “Adotar” e envia o pedido (estado `pending`). Não pode ter dois pedidos ativos para o mesmo animal.
2. Enquanto está pendente, o adotante pode editar ou cancelar o pedido.
3. A organização **aprova** (indicando data e hora de recolha; o animal passa a `reserved`) ou **rejeita** (com motivo).
4. Depois de aprovado, a organização pode **concluir** a adoção (o animal passa a `adopted`) ou **anular** a aprovação (o animal volta a `available`). O pedido e o animal são atualizados no mesmo batch do Firestore (tudo ou nada).
5. O adotante vê a resposta, a data de recolha agendada e o endereço da organização.

Limitação conhecida: se o adotante cancelar um pedido já aprovado, o animal continua `reserved` até a organização o voltar a pôr disponível (as regras não permitem ao adotante alterar o animal). Uma Cloud Function resolveria isto, mas exige o plano Blaze.

## 6. Packages utilizados

| Package | Para quê |
|---|---|
| `firebase_core`, `firebase_auth`, `cloud_firestore` | Backend (autenticação e base de dados) |
| `flutter_riverpod` | Gestão de estado |
| `go_router` | Navegação declarativa e proteção de rotas |
| `flutter_test` | Testes unitários e de widget |

_[Atualizar quando forem acrescentados packages.]_

## 7. Cumprimento dos requisitos

Estado: **Feito**, **Em curso**, **Por fazer**.

| ID | Requisito | Estado | Onde está implementado |
|---|---|---|---|
| RC1 | Autenticação (registo, login, logout, recuperação) | Feito | `lib/features/auth/`, `lib/data/repositories/auth_repository.dart` |
| RC2 | Perfis de utilizador (3 perfis) | Em curso | `lib/data/models/app_user.dart`, `lib/core/router/app_router.dart` |
| RC3 | Permissões no servidor | Feito | `firestore.rules` |
| RC4 | Painel de administração | Por fazer | — |
| RC5 | Dados remotos (tempo real / pull-to-refresh) | Feito | `lib/features/animals/animal_providers.dart`, `lib/features/adoptions/adoption_providers.dart`, `explore_screen.dart`, `adoptions_screen.dart` |
| RC6 | Notificações push | Por fazer | — |
| RC7 | Navegação com proteção de rotas | Feito | `lib/core/router/app_router.dart` |
| RC8 | Gestão de estado (Riverpod) | Feito | `lib/features/**/**_providers.dart` |
| RC9 | Robustez (validação, estados, offline) | Em curso | `lib/core/utils/validators.dart`, `lib/features/shared/async_views.dart` |
| RC10 | Recurso nativo | Por fazer | — |
| RC11 | Testes (5 unitários + 2 de widget) | Feito | `test/` |
| RC12 | Repositório Git | Em curso | — |
| A1 | Pelo menos 12 ecrãs | Em curso | `lib/features/` (10 dos 14 ecrãs previstos) |
| A2 | Pelo menos 3 perfis | Em curso | `lib/data/models/app_user.dart` |
| A3 | CRUD de 2 entidades relacionadas | Feito | animais (`animal_repository.dart`) e pedidos de adoção (`adoption_repository.dart`), ligados por `animalId` |
| A4 | Pesquisa por texto e filtro/ordenação | Feito | `lib/features/animals/animal_filter.dart`, `explore_screen.dart` |
| A5 | Interação entre utilizadores | Feito | pedidos de adoção: a ação do adotante afeta a organização e o estado do animal (`lib/features/adoptions/`) |
| A6 | Upload e apresentação de imagens | Em curso | apresentação feita; upload por fazer |

## 8. Screenshots

_[Adicionar capturas de ecrã: login, feed, explorar, detalhe, formulário, perfil, etc.]_

## 9. Utilização de IA

Toda a utilização de ferramentas de IA está registada em [`UTILIZACAO_IA.md`](UTILIZACAO_IA.md).

## 10. Código de terceiros

_[Indicar aqui a origem de qualquer código copiado ou adaptado (tutoriais, exemplos, outros projetos), tal como no comentário do respetivo ficheiro. Se não houver, escrever "Nenhum".]_

## 11. Créditos

_[Imagens e outros recursos, com licença.]_
