# Memora — Kickoff do desenvolvimento

> Documento de orientação para a implementação do Memora via Claude Code. Revisado em 16/09/2026.
>
> Fontes, em ordem de precedência quando houver conflito:
> 1. Stories e epics no Shortcut (workspace `memora`) — o detalhe de cada entrega
> 2. Este kickoff — decisões que atravessam o produto
> 3. `docs/diagrama-classes.svg` — modelo de domínio vigente
> 4. TCC *Memora: Software para Armazenamento e Gerenciamento de Memórias Pessoais* (Jordanna Bruna Gonçalves Ribeiro, IFG Câmpus Jataí, 2026) — especificação de origem, já com divergências conscientes registradas na §13
>
> Planejamento e andamento **não** ficam aqui: moram em `docs/sprints.md`, que é documento vivo.
>
> Conversa em português. Tudo que é código — classes, métodos, variáveis, tabelas, rotas, commits, comentários — em inglês.

---

## 1. Visão geral

O Memora é um web app para guardar e curar memórias pessoais em forma de álbuns de fotos. Diferente do Google Fotos (armazenamento e recuperação) e de diários como Day One (texto), coloca a curadoria visual no centro: a pessoa cria uma memória com título, data, local e categoria, povoa o álbum com fotos e compõe a apresentação com grade, ajustes e adesivos.

- **Origem:** TCC da Jordanna, IFG Câmpus Jataí
- **Time:** Jordanna — única desenvolvedora e usuária de referência. Implementação via Claude Code
- **Público:** cadastro aberto; não é ferramenta interna
- **Prazo de trabalho:** 15/10/2026, com escopo completo (ver `docs/sprints.md`)
- **Prazo final:** novembro de 2026

## 2. Critério de sucesso

Memora em produção no Render, usado pelo celular, com os cinco epics de produto entregues, testes cobrindo funcionalidades e caminhos de erro, e nenhum arquivo órfão cobrado no bucket.

Cada epic tem um objetivo verificável escrito na mesma forma — "uma pessoa faz X, em produção, pelo celular". Epic sem esse teste passando em produção não está pronto.

## 3. Documentos do projeto

| Documento | Onde | Papel |
|---|---|---|
| Kickoff | `docs/kickoff.md` | Decisões transversais. Muda raramente |
| Sprints | `docs/sprints.md` | Plano semanal, status, retrospectivas e registro de desvios. Atualizado a cada entrega |
| Diagrama de classes | `docs/diagrama-classes.svg` | Modelo de domínio vigente |
| `CLAUDE.md` | raiz | Resumo operacional para o Claude Code, derivado deste kickoff (sc-33) |
| `CONTRIBUTING.md` | raiz | Fluxo de trabalho (sc-33) |
| Shortcut | `app.shortcut.com/memora` | Epics, stories e critérios de aceite |

Ao concluir uma story: atualizar o status no Shortcut **e** em `docs/sprints.md`. Se a story mudar de sprint, registrar no "Registro de desvios".

Quando uma decisão deste kickoff mudar, o kickoff é editado — não se acumula exceção em story.

## 4. Escopo

O número do roadmap não é o id do Shortcut. Nas conversas e nos commits, usar sempre o id (`epic 65`, `sc-118`).

| Roadmap | Epic | Objetivo | Stories |
|---|---|---|---|
| 0 | [15 — Setup do projeto](https://app.shortcut.com/memora/epic/15) | Esqueleto de commit a produção, sem regra de negócio | 14 |
| 1 | [66 — Autenticação no Memora](https://app.shortcut.com/memora/epic/66) | Entrar com Google, conta criada no primeiro acesso, sair, rotas protegidas | 6 |
| 2 | [65 — Guardar uma memória](https://app.shortcut.com/memora/epic/65) | Criar memória e adicionar fotos com direct upload | 7 |
| 3 | [160 — Revisitar memórias](https://app.shortcut.com/memora/epic/160) | Timeline, categorias, busca, filtros, edição, favoritas, exclusão | 8 |
| 4 | [219 — Curar o álbum](https://app.shortcut.com/memora/epic/219) | Grade, reordenação, ajustes de imagem, adesivos | 7 |
| 5 | [264 — Dono dos próprios dados](https://app.shortcut.com/memora/epic/264) | Perfil, exportação e exclusão de conta com janela de arrependimento | 7 |

**Ordem de execução:** 15 → 66 → 65 → 160 → 264 → 219. O epic 15 é pré-requisito de tudo. A curadoria vai por último por ser onde o tempo escapa; exportação e exclusão de conta vêm antes porque sustentam a premissa de preservação e a LGPD.

### Epic 15 — Setup do projeto

- sc-20 Gerar a aplicação Rails com Solid Queue, Cache e Cable
- sc-21 Configuração por variáveis de ambiente com dotenv
- sc-22 Tailwind com daisyUI e Hotwire
- sc-23 ViewComponent e Lookbook
- sc-24 RSpec estruturado na pirâmide de testes
- sc-25 Linters e análise estática
- sc-26 Conventional Commits com commitlint e Husky
- sc-27 Dockerfile multi-stage de produção
- sc-28 CI no GitHub Actions e proteção da branch
- sc-29 Deploy no Render com health check
- sc-30 Logs estruturados e Sentry
- sc-31 Analytics com PostHog
- sc-32 PWA instalável
- sc-33 CLAUDE.md e CONTRIBUTING.md

### Epic 66 — Autenticação no Memora

- sc-67 Credenciais OAuth no Google Cloud Console
- sc-75 Model `User` com identidade do Google
- sc-81 Login com Google criando conta no primeiro acesso
- sc-90 Logout e proteção de rotas autenticadas
- sc-96 Tela de login mobile-first
- sc-103 Caminhos de erro do OAuth e telemetria de autenticação

### Epic 65 — Guardar uma memória

- sc-111 Models `Memory` e `Album`
- sc-118 Criar memória e ver a tela de detalhe
- sc-127 Active Storage com S3 e direct upload
- sc-134 Model `Media` e adicionar fotos ao álbum
- sc-145 Progresso por arquivo e falha individual no upload
- sc-152 Variants com libvips processadas em background
- sc-159 Limpeza periódica de blobs `unattached`

### Epic 160 — Revisitar memórias

- sc-161 Timeline das memórias na home
- sc-169 Carregamento incremental da timeline
- sc-174 Editar memória e escolher a capa
- sc-180 Excluir memória e foto individual
- sc-186 Categorias do usuário
- sc-193 Busca por título, descrição e local
- sc-200 Filtro por categoria e período, combinável com a busca
- sc-208 Favoritar memória e filtrar favoritas

### Epic 219 — Curar o álbum

- sc-220 Arranjos de grade pré-definidos
- sc-226 Reordenar fotos por seleção e troca
- sc-232 Ajuste de brilho, contraste e saturação do álbum
- sc-238 Filtros nomeados como presets de ajuste
- sc-243 Reprocessar derivadas quando o ajuste muda
- sc-249 Model `Sticker` e catálogo de adesivos
- sc-256 Colar e remover adesivos nas posições pré-definidas

### Epic 264 — Dono dos próprios dados

- sc-265 Tela de perfil
- sc-271 Avatar do Google copiado para o storage
- sc-276 Geração do pacote de exportação em background
- sc-282 Índice do pacote em JSON e HTML
- sc-287 Entrega por link temporário e expiração do pacote
- sc-293 Exclusão de conta
- sc-300 Janela de arrependimento na exclusão de conta
- sc-359 Índice do pacote em PDF no lugar do HTML

## 5. Fora do escopo

### Cortes conscientes

Não são esquecimentos. Não implementar "de brinde", e registrar no texto do TCC.

- **Canvas com posicionamento livre** — arrastar, redimensionar e girar no toque é o maior risco do prazo. A grade pré-definida com reordenação entrega álbum apresentável sem ele
- **Adesivo arrastável** — adesivo vai em posições fixas; sem arraste, escala, rotação ou empilhamento
- **Ajuste de imagem por foto** — os parâmetros são do álbum. Clarear só uma foto escura não é possível
- **Exportação renderizada** — foto com filtro e adesivo embutidos. A exportação do MVP é zip com originais e índice, em JSON e em PDF. As miniaturas do PDF saem dos originais, sem ajustes nem adesivos
- **Busca insensível a acento** — `ILIKE` puro; "ferias" não encontra "férias"
- **Provedor de email** — o aviso de exportação pronta chega pela tela via Turbo

### Trabalho futuro

Vídeo. Mapa e coordenadas geográficas. Compartilhamento e colaboração. Hotwire Native. Tela de configurações (notificações, privacidade, aparência). Importação de outros serviços. Outros provedores de login. Offline de verdade.

## 6. Modelo de domínio

Fonte: `docs/diagrama-classes.svg`. Métodos do diagrama viram Ruby idiomático (`pending_deletion()` → `pending_deletion?`, `expired()` → `expired?`).

### `User`

| Campo | Tipo | Notas |
|---|---|---|
| `name` | string | |
| `email` | string | Exibição apenas; nunca é chave de identidade |
| `google_uid` | string | Único, indexado. É a identidade |
| `deletion_requested_at` | datetime | Preenchido durante a janela de arrependimento |
| `avatar` | Active Storage | Cópia do avatar do Google (sc-271), não URL remota |

`has_many :memories`, `has_many :categories`, `has_many :exports`. Métodos: `.from_omniauth(auth)`, `#pending_deletion?`, `#memories_count`, `#media_count`.

Sem `password_digest`. O epic 264 permite editar o nome de exibição sem que o próximo login sobrescreva: `from_omniauth` atualiza email e avatar, mas não o `name` de conta existente.

### `Category`

`user_id`, `name`, `color`. Pertence ao usuário. `has_many :memories, dependent: :nullify` — excluir categoria desassocia, não apaga memórias.

### `Memory`

| Campo | Tipo | Notas |
|---|---|---|
| `user_id` | FK | |
| `category_id` | FK opcional | Memória sem categoria é estado normal |
| `title` | string | |
| `description` | text | |
| `happened_on` | date | Data do acontecimento. Ordena e filtra tudo |
| `location` | string | Texto livre |
| `favorite` | boolean | Default `false` |

`has_one :album, dependent: :destroy`, criado junto com a memória. Métodos: `#cover` (retorna `Media`). Favoritar e desfavoritar são `create` e `destroy` de `resource :favorite` (sc-208), e não um `#toggle_favorite`: cada requisição diz o que quer, então toque duplo ou aba desatualizada não desfaz a marcação por engano.

### `Album`

| Campo | Tipo | Notas |
|---|---|---|
| `memory_id` | FK | Único |
| `layout` | enum `GridLayout` | `two_columns`, `highlight_mosaic`, `single_strip` |
| `filter` | enum | `original`, `sepia` — o tom aplicado antes dos ajustes |
| `brightness`, `contrast`, `saturation` | integer | De `-100` a `100`; nascem neutros (`0`) |
| `curated_at` | datetime | Primeira curadoria do álbum — arranjo, ordem, ajuste ou adesivo (sc-256). Vazio enquanto o álbum é só depósito |

`has_many :media, dependent: :destroy`, `has_many :stickers, dependent: :destroy`. Métodos: `#apply_preset(preset)`, `#preset`, `#reprocess_variants`. Sem título próprio — todos os atributos são de apresentação.

Os filtros nomeados (sc-238) são presets, não um campo: cada um é um nome para valores dos mesmos campos que a pessoa mexe à mão (`Album::PRESETS`: preto e branco, sépia, vívido e suave). Escolher um põe os valores nos controles, "Aplicar" salva como qualquer outro ajuste, e o pipeline e o reprocessamento são os mesmos — nenhuma coluna nova, nenhuma segunda forma de aplicar. Preto e branco é saturação `-100`. Sépia é um tom, que os três controles não fazem; ele fica em `filter`, coluna que já existia, e entra na mesma operação `adjust` do vips com a matriz de `sepia()` do CSS, antes dos três fatores. Por isso `filter` perdeu o valor `black_and_white`: preto e branco como tom esconderia a saturação atrás de um controle que não a mostra. O preset do álbum não é guardado: `#preset` é o que os valores atuais formam exatamente, então mexer num controle depois de escolher um preset faz a tela mostrar "Personalizado", e não um preset que não está mais aplicado. O tom continua até outro preset ou "Restaurar original". Os presets são chips de texto, e a prévia de cada um aparece na grade inteira do editor ao tocar, com o mesmo filtro CSS dos controles (sc-362). Isso substitui a miniatura por preset que a sc-238 previa: a pessoa vê o efeito nas próprias fotos, no tamanho em que vai usá-las, e a tela não ganha uma segunda fileira de imagens para carregar.

### `Media`

`album_id`, `position`, `cover` (boolean), `file` (Active Storage). Métodos: `#move_to_start`, `#move_to_end`, `#swap_with(other)`. Posição atribuída na ordem do upload; a primeira foto do álbum vira capa.

Pertence ao `Album`, não à `Memory`.

### `Sticker`

`album_id` (opcional), `media_id` (opcional), `catalog_key` (string do catálogo da aplicação), `position` (enum `StickerSlot`: `top_left`, `top_right`, `bottom_left`, `bottom_right`, `center`).

**Não é polimórfico.** Um adesivo pode ser do álbum, da mídia ou dos dois ao mesmo tempo; associação polimórfica só admite um dono. São duas referências opcionais com validação de que ao menos uma esteja presente.

Modelado na sc-249:

- **Só `album_id`** é adesivo do próprio álbum, nos cantos ou no centro dele. **Com `media_id`** é adesivo daquela foto, e o `album_id` vem da foto quando não é informado — então `album.stickers` traz tudo o que está colado no álbum numa consulta só, e `Sticker.album_level` separa os do próprio álbum. Foto de outro álbum é recusada. Um check no banco (`stickers_have_an_owner`) recusa adesivo sem nenhuma das duas referências
- **Um adesivo por slot**, já que empilhamento está fora: índice único parcial por (`media_id`, `position`) e, entre os adesivos do próprio álbum, por (`album_id`, `position`), com a validação correspondente no model. A posição é relativa à foto ou ao álbum, nunca coordenada da tela: trocar o arranjo da grade não desloca nenhum adesivo
- **Catálogo** em `StickerCatalog`: SVGs desenhados para o Memora, versionados em `app/assets/images/stickers` e identificados pela chave, com o rótulo no locale (`sticker_catalog.<chave>`). O adesivo guarda a chave, nunca arquivo. Uma chave publicada não é renomeada nem removida, porque há adesivos salvos apontando para ela
- `Album` e `Media` têm `has_many :stickers, dependent: :destroy`. O adesivo não tem arquivo hoje, mas um adesivo enviado pelo usuário teria, e só `destroy` o purgaria — com `delete_all` o arquivo ficaria no bucket sem ninguém perceber. Excluir o adesivo não toca na foto

Colado na sc-256:

- **Composição na renderização**, sobre a derivada, onde quer que a grade apareça (tela da memória e editor). Capa, timeline e escolha de capa mostram a foto sem adesivos: são o rosto da memória, não a composição do álbum, e os cantos do hero já têm controles
- **Tamanho relativo ao que segura o adesivo**: 28% do lado menor do tile, entre 28px e 72px; os do álbum, 16% da largura da grade, entre 44px e 64px. O slot em volta é um quarto maior que o desenho e nunca menor que 44px — é o alvo de toque no modo adesivos
- **Cantos do álbum são os cantos do quadro da grade**, e o centro, o centro dela. O adesivo do álbum sai 12px para fora da borda (dentro da margem de 16px das telas), para se ler como do álbum e não da foto do canto, que recorta os seus ao próprio tile. Fica no lugar quando as fotos mudam; o da foto vai junto com ela
- **Modo adesivos no editor**, com o estado na URL (`?stickers=photos|album`, `&photo=`, `&slot=`), funcionando sem JavaScript. Fotos e álbum são decorados em turnos, porque os alvos dos cantos do álbum caem sobre os dos cantos das fotos. Slot vazio abre o catálogo; slot ocupado abre o catálogo para trocar e o botão de remover. Tudo é salvo no toque, sem confirmação
- O botão de excluir foto da tela da memória fica no meio da borda superior, o único lugar da foto que nenhum slot ocupa

### `Export`

`user_id`, `status` (enum `ExportStatus`: `requested`, `processing`, `completed`, `failed`), `expires_at`, `package` (Active Storage). Método: `#expired?`.

### Armadilhas conhecidas do Rails neste modelo

- **Inflexão de `media`.** Por padrão o ActiveSupport singulariza `media` como `medium`, e `has_many :media` procuraria a classe `Medium`. Declarar `inflect.uncountable "media"` em `config/initializers/inflections.rb` antes de gerar o model
- **`enum` com valor `none`.** O enum gera o scope `Album.none`, que colide com o método do Active Record e faz o Rails levantar erro na carga da classe. Usar `prefix: true` no enum de filtro ou renomear o valor (ex.: `original`)
- **Purga de arquivos em cascata.** Toda cadeia que chega a um attachment usa `dependent: :destroy`, nunca `delete_all` — pular callbacks deixa o arquivo no S3

## 7. Decisões transversais

**Autenticação só por Google.** `omniauth-google-oauth2` com `omniauth-rails_csrf_protection`; o fluxo começa por POST. Sem generator nativo de autenticação do Rails — criaria fluxo por senha que viraria código morto. Não guardar access token sem uso previsto.

**`Current.user` é o ponto único** por onde controllers e views enxergam quem está logado. Toda consulta parte dele (`Current.user.memories.find(params[:id])`). Recurso de outro usuário responde **404, nunca 403** — 403 confirma que o recurso existe.

**Só imagens.** Limite de 15MB por imagem e 10 por envio, validados **no cliente e no servidor**. Com direct upload o arquivo chega ao bucket antes de qualquer código do servidor rodar; a checagem no cliente é o que evita subir 40MB para recusar depois. PNG tem também limite de **25 megapixels** (sc-339): diferente de JPEG e WebP, ele nunca é decodificado já reduzido, e o PNG entrelaçado é aberto inteiro na memória. Os dois lados leem só o cabeçalho do arquivo, sem decodificar a imagem.

**O arquivo original nunca é alterado.** Ajustes e adesivos são camadas. Filtro é aplicado no pipeline do vips ao gerar a derivada, não em CSS. Adesivo é registro separado, composto na renderização; removê-lo devolve a foto intacta.

**Data do acontecimento, não data de criação.** `happened_on` ordena e filtra; `created_at` não participa de nenhuma consulta do produto.

**Nada de órfão pago no bucket.** Blobs `unattached` têm rotina de limpeza (sc-159). Derivadas antigas são purgadas quando o ajuste muda (sc-243), e uma varredura recorrente pega as que escaparem — as anteriores à sc-243 e as de um reprocessamento interrompido (sc-355). Exclusão de foto, memória ou conta purga os arquivos. Pacotes de exportação expirados são removidos por rotina.

**Índice da exportação em JSON e PDF** (sc-359, no lugar do HTML da sc-282). O pacote leva, ao lado dos originais, dois índices para dois leitores. O `index.json` é a portabilidade que a LGPD pede: dados estruturados, para outro serviço ou um script. O `index.pdf` é para a pessoa: capa, uma seção por memória com textos, miniaturas e o caminho de cada original no zip, legível em qualquer celular ou computador sem extrair o pacote e sem o Memora. O HTML ficou de fora porque só funcionava com o zip inteiro extraído — aberto de dentro do zip, como acontece por padrão no Windows e no celular, as fotos não apareciam. O PDF é gerado no job da exportação, com `prawn` (o Rails não gera PDF; Ruby puro, sem dependência de sistema) e fontes TTF do design embutidas para os acentos. As miniaturas são JPEG reduzidos e sem metadados, feitos uma por vez a partir do original com shrink-on-load; uma foto que falha vira um aviso no lugar da miniatura e não derruba a exportação.

**Um caminho só para apagar conta.** "Apagar agora" — oferecido na tela de confirmação e na tela de exclusão pendente — e o job da janela de arrependimento usam o mesmo código. Duas rotinas significam uma delas desatualizada deixando resíduo.

**Privacidade.**
- Grade e lightbox servem sempre a variant, nunca o original — o original carrega geolocalização no EXIF. A tela aponta para o arquivo da própria derivada (`Media#thumbnail`), não para o endereço da variant: esse leva o id assinado do original e, quando a derivada já foi purgada, faz o processo web gerá-la de novo na requisição (sc-243)
- Orientação do EXIF respeitada na exibição; geolocalização não armazenada
- Terceiros (PostHog, Sentry) identificam só pelo id interno, nunca por email ou nome
- O que a pessoa escreveu ou guardou não chega ao PostHog (sc-379): o autocapture registra o clique sem o texto nem os atributos do elemento, e a gravação de sessão mostra todo texto como `***` e toda imagem como um bloco vazio. Os eventos levam só códigos e contagens (o motivo de um envio recusado, nunca o nome do arquivo)
- Exclusão de conta remove a identificação no PostHog e no Sentry

**Álbum vazio é estado normal.** Criar a memória e adicionar fotos são momentos separados, possivelmente em dias diferentes. A tela de detalhe é o centro do fluxo, não o formulário.

## 8. Requisitos não funcionais

- **Mobile-first a partir de 375px.** Todo objetivo de epic é validado pelo celular
- **Alvos de toque** com área maior que o desenho, principalmente adesivos
- **PWA instalável** desde o setup (manifest, ícones, service worker a partir dos stubs do Rails). Sem offline completo
- **Navegadores modernos** (Chrome, Firefox, Safari). Sem legado
- **Trabalho pesado em background**: variants, reprocessamento, zip de exportação, exclusão definitiva. Nada disso roda na requisição
- **Sem N+1 na timeline**: a capa é a primeira imagem do produto; `includes` de capas e variants

## 9. Stack

| Camada | Escolha |
|---|---|
| Linguagem e framework | Ruby e Rails na última versão estável, fixadas em `.ruby-version` e `Gemfile.lock` |
| Banco | PostgreSQL |
| Jobs, cache, cable | Solid Queue (incluindo tarefas recorrentes), Solid Cache, Solid Cable |
| Views | Rails views + Hotwire (Turbo e Stimulus) |
| Componentes | ViewComponent, com Lookbook como biblioteca |
| CSS | Tailwind via `tailwindcss-rails` (binário standalone) + daisyUI via `daisyui.mjs`/`daisyui-theme.mjs` baixados e referenciados por `@plugin` local — sem npm |
| JavaScript | importmap, sem bundler. Node fora do projeto inteiro, não só do build do CSS |
| Autenticação | `omniauth-google-oauth2` + `omniauth-rails_csrf_protection` |
| Storage | Active Storage com Amazon S3 (free tier de 12 meses), direct upload |
| Imagem | libvips via `image_processing` |
| Pacote de exportação | `rubyzip` para o zip e `prawn` para o índice em PDF — o Rails não escreve nenhum dos dois |
| Testes | RSpec com factories |
| Qualidade | `rubocop-rails-omakase`, erb_lint, Brakeman, bundler-audit |
| Commits | Conventional Commits com commitlint + Husky |
| CI | GitHub Actions: lint, RSpec, build da imagem Docker, commitlint |
| Deploy | Render, a partir de Dockerfile multi-stage |
| Logs | Lograge em JSON com request id |
| Erros | Sentry, com exceções do servidor e uma amostra de traces de performance (sem o health check) |
| Produto | PostHog, compatível com Turbo, com as exceções do navegador |

**Dependências mínimas.** Gem nova só quando o Rails não resolve. Busca por escopos e um objeto de filtro, sem gem de busca. Paginação e ordenação de fotos com o que o Active Record oferece antes de considerar gem.

## 10. Arquitetura e padrões

- **Full Rails Way.** MVC, concerns e POROs. Sem service object "porque sim"
- **Lógica de domínio no model**, extraída para concern ou PORO quando o model pesa. Exemplos esperados: objeto de filtro da timeline (PORO), montagem do pacote de exportação (PORO chamado pelo job)
- **Jobs finos**: o job orquestra, o domínio decide
- **Controllers REST.** Ação fora do CRUD vira recurso aninhado (`resource :favorite`, `resource :cover`), no estilo Basecamp
- **Interatividade** com Turbo Frames, Turbo Streams e Stimulus. Sem React/Vue
- **Filtros refletidos na URL**, para que o resultado seja recarregável e o botão voltar funcione

Referências: convenções do Basecamp/37signals; *Layered Design for Ruby on Rails Applications* (Vladimir Dementyev); *Practical Object-Oriented Design in Ruby* (Sandi Metz).

## 11. Interface

- Protótipo de alta fidelidade no Claude Design ("Memora Prototype v2"), enviado ao Claude Code pelo botão **Send**. Seguir o design o mais fielmente possível
- Tokens de cor e tipografia do protótipo em `docs/design/colors_and_type.css` (sc-22) — fonte usada para configurar o tema `memora` do daisyUI
- Componentes do protótipo viram ViewComponents com preview no Lookbook
- Três estados vazios distintos na timeline: nenhuma memória (boas-vindas, aponta para criação), filtro sem resultado (oferece limpar), busca sem resultado (mostra o termo)
- Tutorial de primeiro uso (sc-377), sugerido por um participante da avaliação: quatro passos em tela cheia, no visual do carrossel de login (memória, fotos, álbum, linha do tempo), com "Pular" em todos. Aparece uma vez por conta, no login, e o "já viu" fica no servidor (`users.tutorial_seen_at`), valendo em qualquer aparelho; contas anteriores ao tutorial também o veem, no próximo login. Pode ser revisto pelo perfil e pela timeline vazia. Sem protótipo: segue os tokens e os rótulos reais das telas

## 12. Infraestrutura e configuração

**Configuração exclusivamente por variáveis de ambiente.** dotenv em desenvolvimento e teste, com `.env.example` versionado e `.env` fora do Git. Painel do Render em produção. Sem Rails credentials: `config/master.key` e `config/credentials.yml.enc` removidos, e o entrypoint de produção não depende de `RAILS_MASTER_KEY`.

**Render**, plano gratuito, deploy automático a cada merge na `main`, health check consumido pelo Render. Upgrade para pago só se necessário para a apresentação. Domínio próprio a definir; URL do Render enquanto isso.

**S3** com bucket e credenciais IAM por variável de ambiente. CORS configurado para localhost e para o domínio do Render. Até as credenciais existirem, desenvolvimento usa disco local sem bloquear o restante.

**Google Cloud Console**: redirect URIs registradas exatamente iguais para localhost e para o Render. É a fonte mais comum de erro do epic 66.

**Free tier sempre que possível** — todo recurso pago precisa de justificativa.

## 13. Divergências conscientes do diagrama do TCC

Registradas para não serem "corrigidas" por engano. O diagrama vigente (`docs/diagrama-classes.svg`) já incorpora todas.

| No TCC | Decisão vigente |
|---|---|
| `Usuario.senhaDigest` | Sem senha — só Google OAuth |
| `Memoria.latitude` / `longitude` | Local como texto livre; mapa fora do MVP |
| `Midia.tipo` como enum | Só imagem; entidade `Media` sem tipo |
| `Adesivo` composto só pelo `Album` | Adesivo do álbum, da mídia ou de ambos, com duas referências opcionais |
| Posicionamento livre implícito no álbum | Grades pré-definidas e adesivos em slots fixos |
| Categorias fixas globais | Categorias do usuário, opcionais na memória |
| Sem exportação ou exclusão de conta | `Export` e `deletion_requested_at` para portabilidade e eliminação (LGPD) |
| `Album.filtro` como `FilterPreset` (`none`, `black_and_white`, `sepia`), o preset escolhido | Preset derivado dos valores (`#preset`), sem coluna; `filter` guarda só o tom (`original`, `sepia`), e preto e branco é saturação `-100` (sc-238) |

## 14. Testes

- **RSpec com factories**, estruturado na pirâmide: models e POROs na base, requests no meio, system specs só para os fluxos que o objetivo de cada epic descreve
- Cobrir funcionalidade, erro do usuário (campo obrigatório, arquivo acima de 15MB, mais de 10 fotos, arquivo que não é imagem) e erro da aplicação (falha no S3, falha no vips, callback de OAuth inválido)
- **Isolamento entre usuários** testado em todo recurso: acesso ao recurso de outro usuário responde 404
- **Resíduo zero** testado nas exclusões: nenhum blob e nenhuma linha órfã depois de apagar foto, memória ou conta
- OAuth testado com o mock do OmniAuth, sem chamada real ao Google
- Sem meta numérica de cobertura

## 15. Fluxo de trabalho

- **Shortcut:** stories de fatia vertical, com descrição em prosa (decisão, contexto, o que fazer, referências) e critérios de aceite como tasks. Uma story só vai para Done com todas as tasks marcadas e o comportamento em produção
- **Branches:** uma por story, nomeada com o id (o Shortcut gera o nome). Sem feature flag e sem branch de longa duração
- **Commits:** Conventional Commits, em inglês, com referência à story (`feat(auth): create user on first google login [sc-81]`)
- **`main` protegida:** merge só com CI verde; todo merge vai para produção
- **Paralelismo:** stories sem dependência podem rodar em sessões simultâneas do Claude Code, em branches separadas (preferencialmente com `git worktree`). As trilhas de cada sprint estão em `docs/sprints.md`
- **Ao terminar uma story:** atualizar Shortcut e `docs/sprints.md`

## 16. Pontos em aberto

1. ~~**Disco efêmero do Render no plano gratuito.**~~ Decidido na sc-276, com medição em produção em 2026-11-15: 75,5 GB livres em `/tmp` (disco do host, compartilhado e não garantido) e 512 MB de memória. O zip é montado num arquivo temporário local, um original por vez escrito em pedaços, enviado ao S3 ao final e apagado em seguida. Streaming direto para o S3 sem passar pelo disco fica como trabalho futuro para acervos grandes; a montagem fica num PORO que só recebe onde escrever, para a troca não mexer em estados, job ou tela
2. ~~**Slot `center` do adesivo.**~~ Decidido na sc-249: `center` fica, ao lado dos quatro cantos — a story da modelagem lista o centro entre as posições e o diagrama já o tinha em `StickerSlot`. Vale para a foto e para o próprio álbum, e cada slot comporta um adesivo só
3. ~~**Valores neutros dos ajustes.**~~ Decidido na sc-232: inteiros de `-100` a `100`, com `0` neutro (`Album::ADJUSTMENT_RANGE`), validados no model. Cada passo muda o fator da operação no vips (`Album::ADJUSTMENT_STEPS`): nos extremos, brilho e contraste vão de metade a uma vez e meia, e saturação vai do preto e branco ao dobro. A conta é a de `brightness()`, `contrast()` e `saturate()` do CSS, então a pré-via no navegador usa esses filtros com os mesmos números e fica a um ou dois níveis de cor do que o vips gera. Com os três em `0` a derivada é exatamente a `:grid` que toda foto já tem; cada combinação de valores é uma variant própria, e o original nunca muda. O tom sépia dos presets (sc-238) segue a mesma regra: matriz de `sepia()` do CSS no vips, antes dos três fatores, e o mesmo `sepia()` na pré-via. Sem tom, os fatores mantêm a forma de antes, e álbuns já ajustados continuam com as derivadas que têm
4. **Lookbook em produção.** Decidido: também deve rodar em produção, restrito a usuários internos — mas isso depende de autenticação, que ainda não existe (Epic 66). Até lá, o Lookbook fica só em desenvolvimento (sc-23). Revisitar o gate quando sc-81 (login) landar; o plano anterior de lista de e-mails pode virar um allowlist checado contra `Current.user.email`
5. ~~**Duração da janela de arrependimento e do link de exportação.**~~ Decidido: o pacote fica disponível por 7 dias depois de pronto (sc-287, `Export::AVAILABLE_FOR`) e a conta é apagada 30 dias depois do pedido (sc-300, `User::DELETION_WINDOW`), a janela que as pessoas já conhecem dos grandes serviços. A tela de confirmação oferece as duas formas, atrás da mesma palavra digitada: apagar daqui a 30 dias, a opção em destaque, ou apagar agora (sc-362, como descreve a monografia). Durante a janela a conta só alcança a tela de exclusão pendente, com três saídas: cancelar, baixar o acervo ou apagar agora
6. **Reordenação em álbuns grandes.** Seleção e troca resolve ajustes pontuais; se mover fotos em álbuns de trinta incomodar no uso real, reabrir a discussão do arraste depois do TCC

## 17. Referências

- TCC: *Memora: Software para Armazenamento e Gerenciamento de Memórias Pessoais* — Jordanna Bruna Gonçalves Ribeiro, IFG Câmpus Jataí, 2026. Orientador: Prof. Dr. Flávio de Assis Vilela
- *Layered Design for Ruby on Rails Applications* — Vladimir Dementyev
- *Practical Object-Oriented Design in Ruby* — Sandi Metz
- Convenções do Basecamp/37signals
- Active Storage — direct uploads e transformação de imagens: https://guides.rubyonrails.org/active_storage_overview.html
- image_processing com vips: https://github.com/janko/image_processing/blob/master/doc/vips.md
- omniauth-google-oauth2: https://github.com/zquestz/omniauth-google-oauth2
- omniauth-rails_csrf_protection: https://github.com/cookpad/omniauth-rails_csrf_protection
- LGPD: https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm
