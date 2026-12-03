# Armário Virtual — contexto para o Claude Code

App Android em Flutter para organizar roupas, montar looks em camadas, registrar usos e controlar lavagens. Funciona offline; os dados ficam no celular. Interface e textos em **português do Brasil**.

## Como o APK é gerado

- Não há pasta `android/` versionada. O workflow `.github/workflows/build-apk.yml` roda `flutter create . --platforms=android`, aplica `.github/scripts/patch_android.py` (nome do app, consulta `mailto`, desliga o `lintVital` que trava no plugin image_picker) e faz `flutter build apk --release`.
- Cada push na `main` publica uma versão em **Releases** (`v1.0.<run>`) com `armario-virtual.apk`.
- Se a compilação falhar, o log vai para a branch `ci-logs` (`ci/last-build.log`, `ci/analyze.log`).
- Para rodar localmente: `flutter create . --platforms=android --project-name armario_virtual`, `python .github/scripts/patch_android.py`, `flutter run`.
- Assinatura fixa: o workflow decodifica o secret `ANDROID_KEYSTORE_BASE64` em `android/app/release.jks` e o `patch_android.py` configura o `signingConfig` de release com o secret `ANDROID_KEYSTORE_PASSWORD` (mesma senha para arquivo e chave; apelido `armario` fixo no workflow). Sem o secret, o build do CI falha de propósito (para não publicar APK com chave de debug). A chave nunca vai para o repositório (`*.jks` no `.gitignore`).
- `versionCode` = número da execução do workflow e `versionName` = `1.0.<run>`, então cada APK novo instala por cima do anterior.

## Estrutura (`lib/`)

| Arquivo | Conteúdo |
| --- | --- |
| `models.dart` | Piece, PieceType, ColorTag, Look, UseLog, LookLog, Wash, Removal (com JSON) |
| `catalog.dart` | Tipos padrão, cores, paleta, desenhos das peças (paths SVG 64×64), datas e textos |
| `store.dart` | `Store` (ChangeNotifier global `store`), persistência em JSON no diretório do app, dados de exemplo, seleção do Início, regras de uso/pilha/cesto/lavagem |
| `theme.dart` | Cores (`C`) e tema Material 3 |
| `widgets.dart` | PieceArt (foto ou desenho), SegTabs, Pill, RequiredField, SheetFrame, toast, confirmDialog |
| `home.dart` | Início: carrosséis infinitos (cima, baixo, calçados) com camadas, galeria de acessórios, Pilha/Cesto |
| `sheets.dart` | Abas inferiores: Pilha, Cesto, Confirmar uso, LookFormSheet (criar/editar look: foto opcional, nome, ocasião, cores principais), Ver todas, GalleryGrid |
| `wardrobe.dart` | Guarda-Roupas com busca e filtros em botões (Cor, Tipo, Tag, Status, Estampa, Ordenar; looks: Cor, Ocasião, Favoritos), detalhe da peça, pop-up do look |
| `piece_form.dart` | Cadastro/edição: foto, tipos (e novos tipos), várias cores (e novas), tags, estampa, status |
| `tracking.dart` | Rastreio: períodos e intervalo personalizado, ranking, calendário por peça ou look |
| `menu.dart` | Perfil, regras pós-uso, backup (salvar, enviar, restaurar), dados, feedback por e-mail |
| `backup.dart` | Monta/lê o `.zip` de backup, salvar em arquivo, compartilhar, restaurar, CSV |
| `lists.dart` | Configurações → Listas: editar/apagar cores, tipos, tags e ocasiões |
| `history.dart` | Histórico de usos (aba Histórico do Rastreio): lista look/peças + data, editar data, look e peças, apagar, adicionar uso |
| `weather.dart` | Clima resumido (Open-Meteo, sem chave): busca de cidade, faixa no Início, cache no JSON |

Navegação: `tabIndex` (ValueNotifier) com 4 abas — Guarda-Roupas, Início (padrão), Rastreio, Menu. Barra inferior escura, só ícones.

## Regras de negócio principais

- Status: `guardado` → `emUso` (Pilha) → `cesto` → lavagem → `guardado`.
- Uma peça não pode ter dois usos no mesmo dia.
- Regra pós-uso: a da peça vale mais que a do tipo; tipos de cima/baixo/peça única vão ao cesto, calçados e acessórios são guardados.
- Peças únicas (vestido, macacão) aparecem em cima e embaixo; selecionar numa seção seleciona na outra.
- Até 3 camadas em cima e embaixo; a camada 1 é a interna.
- Look: `colors` (cores principais escolhidas) e `photoPath` (opcional). Sem cores escolhidas, `store.lookColors` usa as cores das peças (filtro e bolinhas).
- Textos curtos: sem subtítulos explicativos; rótulos de 1–3 palavras.
- Sem dados de exemplo: a primeira abertura começa vazia, na aba Guarda-Roupas.
- Grade do Guarda-Roupas: 2 a 4 colunas, ajustada com pinça (`Listener` em `wardrobe.dart`).
- Tema claro/escuro/sistema (`themeMode` em `store.dart`, salvo no JSON). As cores de `C` são `AppColor` (implementa `Color`, lê `appDark`), então funcionam em `const`; trocar o tema remonta o `MaterialApp` (chave). Use sempre tokens de `C`, nunca `Colors.white`/hex soltos para fundos e textos.
- Usos: cada confirmação vira um `Wear` (dia, look opcional, peças). `UseLog`/`LookLog` e os contadores das peças são mantidos pelo `_applyWear` do store; editar ou apagar um uso desfaz e refaz esses efeitos. Dados antigos sem `wears` são migrados agrupando os usos por dia.
- Data do uso: `DayField` (calendário, padrão hoje, sem datas futuras).
- Ocasiões: padrão + `customOccasions` (criadas no formulário do look).
- Cores novas: seletor livre `HsvColorPicker` (matiz, saturação/brilho e código hex).
- Widgets que leem o `store` dentro de um `ListenableBuilder` não podem ser `const` (não seriam redesenhados).
- Listas editáveis: `typeList`, `colorList` e `occasionList` guardam a lista completa (padrão + criadas). Dados antigos (`customTypes`/`customColors`/`customOccasions`) são convertidos ao carregar. Tipo em uso não pode ser apagado.
- Look tem várias ocasiões (`occasions`; `occasion` é só o texto para exibir). JSON antigo com `occasion` é convertido.
- Uso cujas peças são exatamente as de um look salvo fica ligado a esse look (`matchLook`), inclusive usos antigos ao carregar.
- Peça: `photoPath` é a capa e `morePhotos` as demais (backup inclui todas e a foto de perfil).
- Cor secundária laranja (`C.secondary`): barra das abas, contadores, botão "Ver todas" do Início.
- Pilha: modo "Uma a uma" (→ cesto, ← guardar, ↓ pular) ou "Todas".
- Seletores de visualização (`SegTabs`) = abas com barra embaixo (estilo YouTube); opções de filtro = `YtChip`.

## Decisões e diferenças em relação ao prompt original

- Persistência em arquivo JSON + `ChangeNotifier` em vez de Drift/SQLite + Riverpod + GoRouter (sem geração de código). Migrar é possível sem mudar as telas.
- Clima resumido: só cidade manual (sem GPS). Mostra temperatura, condição, mín/máx e chance de chuva; toque atualiza, toque longo troca a cidade. O manifesto ganha a permissão INTERNET pelo `patch_android.py`.
- Backup (`backup.dart`): `.zip` com `armario_virtual.json` + `fotos/`; salvar via `file_picker` (SAF), enviar via `share_plus`, restaurar via `file_picker` (aceita também o JSON antigo da área de transferência). CSV é enviado como arquivo com BOM.

## Diretrizes de interface (resumo)

Grade de 8pt; texto base 16px; um único CTA primário por tela; toque mínimo de 44px; contraste ≥ 4.5:1; estados hover/pressed/focus/disabled/loading; janelas que arrastam para baixo não têm "X"; campos obrigatórios mostram alerta ao sair vazios e nunca são preenchidos automaticamente. Cores: primária `#516B7A`, escura `#344955`, clara `#DCE7ED`, fundo `#F7F9FA`, texto `#1D2930`, texto secundário `#5F6B72`.

## Referências

- Protótipo interativo (design): https://claude.ai/artifact/RaoRQY7cC4DyK37gEjbi1j
- Notas do projeto: cofre Obsidian, pasta "Armário Virtual" (Prompt de Desenvolvimento e Diretrizes de UI e UX).
