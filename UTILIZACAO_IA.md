# Utilização de IA

Documento exigido pelo enunciado de Programação para Mobilidade. Regista **que ferramenta** foi usada, **para quê** e **em que partes do código**. A IA é um apoio: cada elemento do grupo tem de conseguir explicar o código na defesa.

**Grupo:** _[Nome 1]_, _[Nome 2]_, _[Nome 3]_

## Ferramentas usadas

| Ferramenta | Utilizadores |
|---|---|
| Claude (Anthropic) | _[quem usou]_ |

## Registo

| Data | Ferramenta | Quem | Para quê | Onde (ficheiros / partes do código) | Revisto e testado por |
|---|---|---|---|---|---|
| 13/11/2026 | Claude | _[nome]_ | Planeamento do projeto: ordem de trabalho, divisão por elementos, requisitos do enunciado | Sem código | — |
| 13/11/2026 | Claude | _[nome]_ | Estrutura do router (go_router), proteção de rotas por autenticação e perfil, providers de sessão | `lib/core/router/`, `lib/features/auth/auth_providers.dart`, `lib/main.dart` | _[nome]_ |
| 13/11/2026 | Claude | _[nome]_ | Regras de segurança do Firestore | `firestore.rules` | _[nome]_ |
| 13/11/2026 | Claude | _[nome]_ | Modelos de dados em Dart (`fromMap`/`toMap`, enums) | `lib/data/models/`, `lib/core/utils/converters.dart` | _[nome]_ |
| 13/11/2026 | Claude | _[nome]_ | Autenticação: repositório, ecrãs de login, registo, recuperação de password, conta bloqueada, perfil mínimo, validadores | `lib/data/repositories/auth_repository.dart`, `lib/features/auth/`, `lib/features/profile/`, `lib/core/utils/validators.dart` | _[nome]_ |
| 14/11/2026 | Claude | _[nome]_ | Funcionalidade de animais: repositório, providers, filtros e pesquisa, feed, explorar, detalhe, formulário | `lib/data/repositories/animal_repository.dart`, `lib/features/animals/`, `lib/features/shared/async_views.dart`, `lib/core/utils/formatters.dart` | _[nome]_ |
| 13–14/11/2026 | Claude | _[nome]_ | Testes unitários e de widget | `test/` | _[nome]_ |
| 13–14/11/2026 | Claude | _[nome]_ | Ajuda na configuração do ambiente (Flutter, Firebase CLI, FlutterFire, Gradle/NDK, problemas com acentos no caminho do projeto, Git no Android Studio) | Sem código no repositório | — |
| 14/11/2026 | Claude | _[nome]_ | Rascunho deste documento e do README | `README.md`, `UTILIZACAO_IA.md` | _[nome]_ |
| 16/11/2026 | Claude | _[nome]_ | Pedidos de adoção: repositório, lógica da decisão (estado do animal), providers, formulário, lista e detalhe com as ações da organização, e rotas | `lib/data/adoption_logic.dart`, `lib/data/repositories/adoption_repository.dart`, `lib/features/adoptions/`, `lib/features/auth/user_providers.dart`, `lib/core/router/app_router.dart`, `lib/core/utils/formatters.dart` | _[nome]_ |
| 16/11/2026 | Claude | _[nome]_ | Testes dos pedidos de adoção | `test/adoptions_test.dart` | _[nome]_ |
| 16/11/2026 | Claude | _[nome]_ | Correção de avisos do `flutter analyze` (uso do BuildContext depois de `await` e elemento null-aware) | `lib/features/adoptions/adoption_detail_screen.dart`, `lib/features/adoptions/widgets/adoption_widgets.dart` | _[nome]_ |
| 16/11/2026 | Claude | _[nome]_ | Remoção da faixa de debug (`debugShowCheckedModeBanner`) | `lib/main.dart` | _[nome]_ |
| 16/11/2026 | Claude | _[nome]_ | Relatório de estado em Word: o que está feito, o que falta e explicação das partes da app | `Patas_e_Lares_Relatorio_Checkpoint.docx` (documento, não código) | _[nome]_ |
| 16/11/2026 | Claude | _[nome]_ | Atualização do README e deste registo com a funcionalidade de pedidos de adoção | `README.md`, `UTILIZACAO_IA.md` | _[nome]_ |

## Como usámos a IA

_[Descrever em poucas linhas: o que pedimos, o que alterámos ou rejeitámos, como verificámos que o código funcionava (testes, execução no telemóvel, consola do Firebase), e o que cada elemento sabe explicar.]_

## Notas

- Atualizar esta tabela **sempre que se usar IA**, com a data e as partes do código afetadas.
- Código copiado ou adaptado de tutoriais, exemplos ou outros projetos (não de IA) deve ser identificado num comentário no ficheiro e no README.
