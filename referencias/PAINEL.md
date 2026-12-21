# Amandaconda — Painel de Referências

**Pasta:** `C:\Users\bruno\Desktop\AmandacondaGodot\referencias`  
**Data:** 2026-12-19  
**Origem:** `Amandanca_Inventario_2026-12-19.csv` — 4.869 linhas de dados, 3 projetos  
**Regra:** cópia byte-a-byte, com verificação de tamanho e SHA-256. Nenhum original foi movido ou apagado.

> O inventário cobre três projetos: `Godot/UE (Documents/amandaconda)`, `Python (Desktop/Amandaconda)` e `Downloads (ativos soltos)` (8 arquivos soltos). Este painel usa os dois projetos de jogo e o protótipo `AmandacondaGodot`; os 8 arquivos soltos do Downloads não foram usados.

## 0. Como usar este painel

- `docs/` — design, roteiro, arte e números em texto.
- `dados/` — JSON de balance, sprites, campus e a paleta.
- `audio-narrador/` — 22 falas do narrador, o manifesto e o índice com transcrição.
- `imagens/` — concept, cenário, UI, sprites e referências visuais.
- `personagens/` — retratos de chefes e texturas/prévias do modelo do jogador.
- `PAINEL.md` — este índice, a história, a ordem dos chefes, as mecânicas, a progressão e o que levar para o Godot.

Todas as cópias foram conferidas contra o original por tamanho e SHA-256. Os arquivos-fonte continuam nos mesmos caminhos.

---

## 1. Índice por categoria

### 1.1 `docs/` — 9 arquivos, 108.916 bytes (0,11 MB)

| Arquivo | Tamanho | Descrição |
|---|---:|---|
| `GDD-5.3.md` | 32.576 | Design 5.3. Progressão linear (LuanEvil → Renanligno → Balarrals → Marlombólico → Amandaconda), arenas dimensionais, narrativa reativa e entrega em Unreal 5. Inclui pilares, jogador, inimigos comuns, os quatro minichefes, a Amandaconda em duas fases, mapa/soft locks, morte, progressão por pendrive/Bytes/Patches/Drivers, identidade visual e fora de escopo. |
| `GDD-5.2.md` | 32.480 | Design 5.2. Mesma base narrativa, mas campus aberto e chefes-base opcionais na ordem em que o jogador se sentir capaz; Marlombólico e Amandaconda como finais. Útil para ver o que mudou para 5.3: linear, arenas dimensionais e narrativa reativa. |
| `GDD-conceito-terror.md` | 10.741 | Versão 0.1 do conceito "terror": primeira pessoa, 30–40 minutos, bolsista no laboratório, Amanda chefe da TI transformada em monstro, poderes de administrador (portas, câmeras, luz, ar, alto-falantes) e prazo de 16 semanas. É a origem do pitch, não o design final. |
| `ROADMAP-unreal.md` | 8.949 | Roteiro de 8 semanas para a fase Unreal 5, sequência de produção atual, decisões herdadas, recursos gratuitos, riscos e reações. Cita as 22 falas importadas como `SoundWave`, 36 assets de áudio, 27 testes focados e a ausência de pacote standalone Unreal. |
| `ROADMAP-pygame.md` | 5.797 | Roteiro de 8 semanas para a fase 1 em Pygame 2D, as duas regras técnicas inegociáveis (números em dados, segundos nunca quadros), riscos de pixel art e próximos passos imediatos. |
| `ROADMAP-conceito-terror.md` | 4.696 | Roteiro da fase de conceito "terror", ligado ao GDD 0.1: escopo, ordem de trabalho e decisões iniciais do projeto. |
| `ARTE.md` | 8.069 | Especificação de arte: paleta de 32 cores, tamanhos de canvas/hitbox por entidade, 129 quadros originais + 24 recolorações do Balarrals, prioridade de desenho, validador e ajustador para arte externa, âncora no chão e direção sempre para a direita. |
| `NUMEROS.md` | 4.559 | Tabela de medição de balanceamento: jogador, rolamento, ataques, cura e modelo por chefe. A maior parte das células está em branco de propósito — é a ferramenta para descobrir os números na fase 1, com tempos em segundos e regra de nunca escrever número dentro do código. |
| `intro.txt` | 1.049 | Texto de abertura do jogo. Formato: linha `#` é só comentário, linha `>` sai destacada, linha `=` sai como título; linhas vazias/espaço preservam o ritmo. Conta o chamado no laboratório 2, a catraca travada, os amigos no prédio e a Amandaconda tomando café na porta. |

### 1.2 `dados/` — 4 arquivos, 15.861 bytes (0,02 MB)

| Arquivo | Tamanho | Descrição |
|---|---:|---|
| `balance.json` | 5.428 | Números da fase 1: jogador (100 de vida, 100 de vigor, 118/195 px/s, rolamento 0,42 s com i-frames 0,05–0,31 s), teclado e vírus (prep/acerto/recuperação, dano, custo de vigor, alcance, velocidade/projectil), drops de Bytes, 3 slots de Patch (hotfix_vigor 80, daemon_safe 120, macro_dano 160), risco de mapa, timing do intro e o único chefe com números completos: Balarrals (220 de vida). Os outros chefes dependem da medição do `NUMEROS.md`. |
| `sprites.json` | 5.212 | Regras de folha (PNG transparente, sem anti-aliasing, paleta `docs/arte/paleta.gpl`, quadros lado a lado, base do canvas no chão, desenhar sempre para a direita) e especificações de 11 entidades: player, pendrive, chatana, portara, net, luanevil, renanligno, balarrals (espelha o player), marlombolico e amandaconda. Inclui canvas, hitbox, animações, quantidade de quadros e duração por quadro. |
| `campus_unreal.json` | 3.965 | Fluxo da versão Unreal: menu → intro → loadout → spawn → campus aberto; escolas Físico/Especial; 7 zonas com coordenadas Unreal, nota de arena em Godot, chefe e lição; inimigos comuns como "lixo"; e soft locks por número de chefes. É a ponte entre o design e o blockout. |
| `paleta.gpl` | 1.256 | Paleta de 32 cores em formato GIMP/Aseprite, usada por `ARTE.md` e `sprites.json`. É suporte à especificação de arte, não um documento de design. |

### 1.3 `audio-narrador/` — 24 arquivos, 7.368.938 bytes (7,37 MB)

- `manifest.json` (5.200): voz `pt-BR-AntonioNeural`, taxa `-12%`, pitch `-15 Hz`, formato WAV PCM s16le mono 24 kHz; 22 linhas com `key`, `file`, `status` e `text`; aviso de redistribuição da voz sintetizada por Edge TTS.
- `INDEX.md` (4.198): lista das 22 falas com número, key, arquivo, duração, bytes, status e texto.
- 22 WAVs, no total de **7.359.540 bytes**. Todos têm status `generated`.

| # | key | arquivo | duração |
|---:|---|---|---:|
| 1 | `opening` | `Narrator_opening.wav` | 6,91 s |
| 2 | `defeated:LuanEvil` | `Narrator_defeated_luanevil.wav` | 8,52 s |
| 3 | `defeated:Renanligno` | `Narrator_defeated_renanligno.wav` | 6,84 s |
| 4 | `defeated:Balarrals` | `Narrator_defeated_balarrals.wav` | 6,12 s |
| 5 | `defeated:Marlombolico` | `Narrator_defeated_marlombolico.wav` | 7,10 s |
| 6 | `defeated:Amandaconda` | `Narrator_defeated_amandaconda.wav` | 6,77 s |
| 7 | `discovery:matricula` | `Narrator_discovery_matricula.wav` | 6,05 s |
| 8 | `discovery:chamado` | `Narrator_discovery_chamado.wav` | 6,34 s |
| 9 | `discovery:foto` | `Narrator_discovery_foto.wav` | 7,75 s |
| 10 | `discovery:saida` | `Narrator_discovery_saida.wav` | 7,01 s |
| 11 | `arena:Renanligno` | `Narrator_arena_renanligno.wav` | 7,54 s |
| 12 | `arena:Balarrals` | `Narrator_arena_balarrals.wav` | 7,13 s |
| 13 | `arena:Marlombolico` | `Narrator_arena_marlombolico.wav` | 7,03 s |
| 14 | `arena:Amandaconda` | `Narrator_arena_amandaconda.wav` | 6,50 s |
| 15 | `gate-open:Renanligno` | `Narrator_gate_open_renanligno.wav` | 7,27 s |
| 16 | `gate-open:Balarrals` | `Narrator_gate_open_balarrals.wav` | 7,27 s |
| 17 | `gate-open:Marlombolico` | `Narrator_gate_open_marlombolico.wav` | 6,53 s |
| 18 | `gate-open:Amandaconda` | `Narrator_gate_open_amandaconda.wav` | 7,18 s |
| 19 | `locked:Renanligno` | `Narrator_locked_renanligno.wav` | 6,96 s |
| 20 | `locked:Balarrals` | `Narrator_locked_balarrals.wav` | 6,50 s |
| 21 | `locked:Marlombolico` | `Narrator_locked_marlombolico.wav` | 7,42 s |
| 22 | `locked:Amandaconda` | `Narrator_locked_amandaconda.wav` | 6,55 s |

Grupos: 1 abertura, 5 derrotas, 4 descobertas, 4 entradas de arena, 4 aberturas de caminho e 4 travas. O total da pasta (24 arquivos) inclui o manifesto e o índice.

### 1.4 `imagens/` — 50 arquivos, 24.387.585 bytes (24,39 MB)

#### `imagens/concept/` — 16 arquivos, 5.303.270 bytes (5,30 MB)

Renders/concept do roster antigo do Godot, mais 3 fotos de referência.

| Arquivo | Descrição |
|---|---|
| `amandaconda-3d.png` | Render/concept da Amandaconda: humanoide com traços de serpente, cauda longa. |
| `balarrals-3d.png` | Concept do Balarrals, o espelho do jogador. |
| `chatana-3d.png` | Concept da Chatana, a webcam/caixa pequena e irritante. |
| `chatana-foto.jpg` | Foto de referência da Chatana. |
| `chatana-v2.png` | Versão 2 do concept da Chatana. |
| `joaosias-3d.png` | Concept de Joãosias, um dos amigos no roster. |
| `joaosias-v2.png` | Versão 2 do concept de Joãosias. |
| `luanevil-3d.png` | Concept do LuanEvil, o tanque do refeitório. |
| `marlombolico-3d.png` | Concept do Marlombólico, o magro de boné e chinelo. |
| `net-3d.png` | Concept da Net, a antena parabólica alta e fina. |
| `net-foto.jpg` | Foto de referência da Net. |
| `net-v2.png` | Versão 2 do concept da Net. |
| `portara-3d.png` | Concept da Portara, a porta-andante larga. |
| `portara-foto.jpg` | Foto de referência da Portara. |
| `portara-v2.png` | Versão 2 do concept da Portara. |
| `renanligno-3d.png` | Concept do Renanligno, o magro alto do laboratório. |

#### `imagens/concept-v2/` — 5 arquivos, 12.703.069 bytes (12,70 MB)

Portraits concept em alta resolução (1024×1536), um por chefe final/base: `amandaconda-v2.png`, `balarrals-v2.png`, `luanevil-v2.png`, `marlombolico-v2.png` e `renanligno-v2.png`. São as versões mais recentes/legíveis para referência de cor, expressão e formato.

#### `imagens/cenario/` — 13 arquivos, 3.746.544 bytes (3,75 MB)

Concepts de cenário em 1280×720 (exceto o layout do hub) e a cena da porta.

| Arquivo | Descrição |
|---|---|
| `approach-porta.png` | Abordagem à porta: restrito vermelho, fitas de emergência, gargala longa. |
| `bandeijao.png` | Bandejão em greve: bandejas como armadura, gordura, mesas viradas, laranja sujo. |
| `corredor-bandejao.png` | Ramal do bandejão. |
| `corredor-eixo.png` | Corredor de eixo central. |
| `corredor-lab.png` | Ramal do laboratório. |
| `corredor-servidores.png` | Ramal da sala dos servidores. |
| `fachada-faculdade.png` | Fachada real da Univassouras/Maricá à noite, em tom Souls. |
| `hub-map-layout-v1.png` | Layout do hub, versão 1, em quadro 1024×1024. |
| `lab.png` | Laboratório: monitores azuis, emaranhado de cabos, PCs mortos, ciano frio. |
| `patio.png` | Pátio interno: jaula aberta, cadeiras em círculo, fresta do céu noturno, roxo-cinza. |
| `praca-central.png` | Praça central: cruzamento aberto, bandeiras cansadas, luz âmbar suave. |
| `safe-entrada.png` | Entrada/safezone: zumbido fluorescente, notebook brilhando, cadeiras de plástico, verde-âmbar fraco. |
| `servidores.png` | Sala dos servidores: canyon de racks, piscas verdes, piso frio, verde terminal. |

> `cena-da-porta-v2.png` era idêntico, byte a byte, a `menu-bg.png`. Mantive uma cópia em `imagens/ui/` e removi a duplicata de `imagens/cenario/`; o original em `docs/arte` não foi tocado.

#### `imagens/ui/` — 3 arquivos, 2.597.694 bytes (2,60 MB)

| Arquivo | Descrição |
|---|---|
| `menu-bg.png` | Fundo do menu, 2.581.188 bytes; é o mesmo arquivo de `cena-da-porta-v2.png`. |
| `tela-abertura.png` | Tela de abertura do jogo. |
| `tela-abertura-titulo.png` | Tela de abertura com o título. |

#### `imagens/sprites/` — 11 arquivos, 24.852 bytes (0,02 MB)

Folhas de sprite do protótipo 2D. A contagem exata de quadros e as durações estão em `dados/sprites.json`; não confira contando pixels aqui.

| Caminho | Descrição |
|---|---|
| `sprites/amandaconda/andando.png` | Folha de andar da Amandaconda. |
| `sprites/amandaconda/parado.png` | Folha de parado da Amandaconda. |
| `sprites/balarrals/parado.png` | Folha de parado do Balarrals (recoloração/espelho do player). |
| `sprites/luanevil/bosses-parado.png` | Folha de parado do chefe LuanEvil, versão `bosses`. |
| `sprites/luanevil/parado.png` | Folha de parado do LuanEvil. |
| `sprites/marlombolico/parado.png` | Folha de parado do Marlombólico. |
| `sprites/pendrive/parado.png` | Folha de parado do pendrive. |
| `sprites/player/andando.png` | Folha de andar do jogador. |
| `sprites/player/lancar.png` | Folha de lançamento/ataque especial do jogador. |
| `sprites/player/no_ar.png` | Folha de jogador no ar. |
| `sprites/player/parado.png` | Folha de parado do jogador. |

#### `imagens/referencia/` — 2 arquivos, 12.156 bytes (0,01 MB)

| Arquivo | Descrição |
|---|---|
| `jogo-com-sprite.png` | Print pequeno mostrando um sprite em contexto de jogo. |
| `paleta.png` | Amostra da paleta de 32 cores. |

### 1.5 `personagens/` — 10 arquivos, 34.182.278 bytes (34,18 MB)

#### `personagens/retratos/` — 5 arquivos, 8.000.398 bytes (8,00 MB)

Retratos em close de cada chefe, em 1024×1024: `amandaconda-retrato.png`, `balarrals-retrato.png`, `luanevil-retrato.png`, `marlombolico-retrato.png` e `renanligno-retrato.png`. Servem para o cartão de entrada de chefe, com a interface temática de cada um (cardápio, erro de sistema, formulário, terminal, crachá/ficha).

#### `personagens/texturas/` — 5 arquivos, 26.181.880 bytes (26,18 MB)

Texturas/prévias de albedo do modelo rigido do Player, vindas do roster antigo do Godot. Não são sprites: são materiais para o 3D.

| Arquivo | Tamanho |
|---|---:|
| `Player_Image_0.png` | 1.469.800 |
| `Player_Image_1.png` | 8.332.916 |
| `Player_Image_2.png` | 88.732 |
| `Player_Image_3.png` | 9.284.080 |
| `Player_player_albedo_preview.png` | 7.006.352 |

### 1.6 Contagens por pasta e subpasta

| Pasta / subpasta | Arquivos | Bytes | MB |
|---|---:|---:|---:|
| `docs/` | 9 | 108.916 | 0,11 |
| `dados/` | 4 | 15.861 | 0,02 |
| `audio-narrador/` | 24 | 7.368.938 | 7,37 |
| `imagens/` | 50 | 24.387.585 | 24,39 |
| `personagens/` | 10 | 34.182.278 | 34,18 |
| **Total do conteúdo** | **97** | **66.063.578** | **66,06** |
| `imagens/cenario/` | 13 | 3.746.544 | 3,75 |
| `imagens/concept/` | 16 | 5.303.270 | 5,30 |
| `imagens/concept-v2/` | 5 | 12.703.069 | 12,70 |
| `imagens/referencia/` | 2 | 12.156 | 0,01 |
| `imagens/sprites/` | 11 | 24.852 | 0,02 |
| `imagens/ui/` | 3 | 2.597.694 | 2,60 |
| `personagens/retratos/` | 5 | 8.000.398 | 8,00 |
| `personagens/texturas/` | 5 | 26.181.880 | 26,18 |

Os 60 arquivos de imagem (`imagens/` + `personagens/`) somam 58.569.863 bytes, bem abaixo do limite de ~200 MB. Os 22 WAVs somam 7.359.540 bytes, abaixo do limite de 50 MB. Este `PAINEL.md` não está incluído nos totais acima.

---

## 2. História resumida

A faculdade não fechou: ela suspendeu. De dia é matrícula, RU, laboratório e fila de Wi-Fi; de noite vira outro lugar — luz de emergência, impressora em loop, bandejão em greve eterno, laboratório com uma bolinha colorida girando em um Mac que ninguém desligou. Corredores conectam salas que de dia não se encostam; servidores "já iam ser desativados em 2014".

Você não tem nome na ficha e não é o escolhido. É quem ficou, voltou ou abriu o chamado errado às 23:47. A interface fala com você como um terminal meio morto: `SESSION_STUCK.`, `RECOVER DATA.`, `FIND EXIT.` O objetivo oficial é sair, mas a placa ao lado tem uma pichação: "não existe saída". Explorar não é turismo: é fechar tickets, recuperar Bytes, achar atalhos e descobrir o que o campus está segurando para não deixar você ir embora.

Os quatro amigos viraram lendas de corredor — processos que não morreram. Personalidades engolidas pela noite e regurgitadas como chefes: LuanEvil, Renanligno, Balarrals e Marlombólico. Matá-los não é assassinato na história: é fechar o chamado deles, roubar o que sobrou de útil (a habilidade) e provar que você aguenta o plantão.

A Amandaconda é a quinta e o chefe final. Ninguém sabe a idade dela; as teorias são todas ruins e todas verdadeiras o suficiente: arca de Noé, primeira rede da faculdade, ou quem bate em criança e tranca no lab. Ela fala como tiozão de informática das antigas — "já tentou desligar e ligar de novo?", "isso aí é cache", "na minha época a gente compilava e rezava". O mistério não é a idade: é o papel dela.

Ela não guarda a saída para te impedir. Ela é o teste da saída. O campus à noite é o limbo do plantão eterno, e ela é root. Você só sai se ela decidir que você aguentou. A luta começa com ela de boa, no cigarro e o café; para ela, sua jornada inteira foi o tempo de um café. No fim ela não morre: levanta, pega a xícara e te oferece — "toma. Agora você é do plantão." Você não derrotou a Amandaconda; você foi aceito. A sessão fecha, e a saída existe porque ela deixou.

Tom: grave e macabro, com humor seco de plantão e pausas/dúvidas em vez de explicar tudo. A história mora no campus e nas pistas, não só na abertura.

---

## 3. Ordem dos chefes

Progressão 5.3, linear. Cada vitória remove um obstáculo físico do campus e abre o trecho seguinte; a sinalização é diegética (objetos, luzes, inscrições, mudança de cenário), nunca parede invisível.

| # | Chefe | Arena / local | Lição | Habilidade premiada | Observações |
|---:|---|---|---|---|---|
| 1 | **LuanEvil** | Bandejão / refeitório, com mesas viradas, faixas nas vigas, avental RU e armadura de bandeja | Gerenciamento de espaço: a arena vai ficando coberta de pipoca doce grudenta; você começa com espaço e termina sem lugar para rolar | **Caramelo** — poça que freia inimigos/chefe por um instante | Tanque lento e imparável; começa com fone no pescoço e trilha abafada; na metade da vida coloca o fone, a música estoura, acelera e o caramelo se espalha mais rápido. Não é segunda fase com golpe novo: é uma escalada de áudio/animação. Custo de produção baixo. |
| 2 | **Renanligno** | Laboratório de informática, com Mac travando e bolinha colorida | Paciência: não role por reflexo. Os ataques saem fora do tempo; fantasmas atrasados executam primeiro e o corpo repete meio segundo depois. O MacBook trava e, ao destravar, ele libera o acúmulo | **Eco** — golpe fantasma que acerta depois, na mesma pose | Maior dano dos quatro; fantasmas são cópias translúcidas do mesmo esqueleto com atraso, então não custam animação nova. Custo baixo. |
| 3 | **Balarrals** | Pátio interno, aberto, sem cenário atrapalhando | Disciplina: duelo espelho contra o próprio moveset, com a mão trocada. Provocar e atacar na raiva é punido | **Espelho** — contra-golpe curto se você rolar *através* do ataque inimigo | Usa exatamente as animações/ataques/esquiva/vigor do jogador; a diferença é a mão e o sorriso debochado. É o mais barato de construir (reaproveita 100% do jogador), então deve ser o primeiro a ser feito, mesmo sendo o terceiro a ser jogado. |
| 4 | **Marlombólico** | Sala dos servidores, racks e cabeamento, trancada até 3 chefes-base | Manter a calma quando o jogo mente: inverte controles, esconde a barra de vida, mostra barra falsa, faz clone e mexe na interface | Nenhuma habilidade jogável; a recompensa é abrir o caminho para a Amandaconda | Único chefe que quebra a quarta parede, e funciona porque o jogador é você mesmo. Corpo magro, alto, boné para trás, chinelo, uma mão no bolso; o mais difícil dos quatro sem se esforçar. Custo médio-baixo: quase tudo é interface e um duplicado do modelo. |
| 5 | **Amandaconda** | Porta de saída / arena dimensional: ela está encostada na porta, fumando, com café apoiado num parapeito; a pichação "não existe saída" fica no enquadramento | Chefe completo em duas fases; telegrafia generosa na fase 1, intensidade na fase 2; distância nunca é segurança total e proximidade nunca é morte garantida | Nenhuma habilidade: entrega o final/aceitação | Humanoide com traços de serpente, sempre com cauda longa como arma principal. Fase 1: investida, combo de garras, chicotada de cauda (rolar para o lado não salva; pular/rolar para trás), bote e cuspe. Fase 2: giro de cauda 360° em duas voltas (a segunda mais rápida), constrição nas colunas e combo estendido de cinco golpes com pausa proposital. Regras de justiça: pose de preparo visível, sem mudar de direção no meio, janela real de punição. Ela não morre; oferece o café e você é aceito. |

Ordem de construção sugerida: Balarrals primeiro (mais barato, testa o duelo espelho), depois LuanEvil e Renanligno, então Marlombólico e por fim a Amandaconda, que concentra o orçamento extra.

---

## 4. Mecânicas

### 4.1 Escola e moveset
- **Físico** — teclado, combate curto, combo, dano estável. **Especial** — bola de vírus, projétil com bounce, dano por acerto menor, alcance maior.
- A escolha é feita no início e, na fase 1, você usa só a arma escolhida na run inteira. Trocar de arma some do moveset. O segundo slot é meta esticada (Driver), não entrega mínima.
- Ações: ataque leve, ataque pesado carregável, esquiva/rolamento com i-frames, pulo, vigor (correr/rolar/atacar consome; regenera parado), cura limitada e lenta (punível), e uma habilidade de chefe por vez.
- Não existe escudo, aparo, troca de arma no meio da run ou inventário/árvore de talento/loja.

### 4.2 Números-base (`balance.json`)
- Jogador: 100 de vida, 100 de vigor, velocidade 118 px/s (walk) e 195 (run), aceleração/atrito/gravidade conforme o JSON, rolamento 0,42 s com i-frames de 0,05 a 0,31 s e custo de 25 de vigor; dano recebido tem 0,7 s de i-frame, 0,28 s de travamento e empurro 90.
- Teclado: leve 12 de dano / 16 de vigor, prep 0,09 s, acerto 0,07 s, recuperação 0,20 s, alcance 26, altura 24, avanço 70, 3 golpes no combo; pesado 26 (45 carregado) / 32, prep 0,26, acerto 0,10, recuperação 0,38, alcance 34, altura 30, avanço 110, carga máxima 0,70.
- Vírus: leve 9 / 14, prep 0,10, acerto 0,06, recuperação 0,22, projétil 240 px/s, gravidade 120, vida 1,1 s, raio 5, bounce 0,35; pesado 18 (32 carregado) / 28, prep 0,28, acerto 0,08, recuperação 0,40, 180 px/s, gravidade 60, vida 1,6 s, raio 8, bounce 0,55, carga máxima 0,55.
- Inimigos comuns: Chatana 28 de vida, 8 de dano, intervalo 2,0 s, prep 0,40, acerto 0,35, recuperação 0,50, raio 54; Portara 70 de vida, 16 de dano, velocidade 45, intervalo 1,8 s, prep 0,50, acerto 0,14, recuperação 0,70, alcance 28, altura 36. A Net não tem linha própria no `balance.json`: é antena que marca e causa dano contínuo, e ensina a usar cobertura e fechar distância.
- Balarrals (único chefe com números completos): 220 de vida, 14/28 de dano, intervalo de decisão 0,55 s, alcance 28/36, prep 0,12/0,32, acerto 0,08/0,10, recuperação 0,22/0,40, velocidade 130, retry 1,2 s. Os outros chefes precisam da medição do `NUMEROS.md`.
- Mapa de risco: 1680×270, safe de 360, 5–8 plataformas, larguras/espaços/alturas limitadas, 2 pendrives; é o gerador/sala de risco, não o mapa final.

### 4.3 Pendrive (escolha dupla, estilo Dead Cells)
- No chão da sala de risco, ao pegar, pausa breve e oferece duas opções para um único pendrive: **Físico** (âmbar) = +8% cumulativo no dano da escola Físico e +18 de vida máxima; **Especial** (verde neon) = +15% cumulativo no dano da escola Especial e +8 de vida máxima.
- Fórmula: `dano = base × (1 + taxa)^nível_da_escola`. Pegar da cor errada dá pouca vida e quase nenhum dano — o "off-color" do Dead Cells. Com o segundo slot, isso vale de verdade para a segunda arma.
- 1–2 pendrives por sala de risco; ao aplicar, cura a vida ganha no máximo. O último chefe ainda exige esquivar: o pendrive acelera a run, não trivializa.

### 4.4 Bytes, Patches e Drivers
- **Bytes** é moeda de mundo de TI (dados recuperados), não coin/chip/gema. HUD em `KB` (`MB` acima de 1024). Drops: Chatana 24–40, Portara 48–72, Net 32–56; chefes não dropam Bytes. Gasto no Servidor de backup/hub.
- **Patches** são passivas da playthrough, equivalentes às mutações: até 3 slots equipados, comprados/ativados com Bytes, valem até o fim da playthrough (morrer no chefe não apaga; reiniciar do menu zera). Catálogo inicial: `hotfix_vigor` 80 (+20 vida máxima), `daemon_safe` 120 (+15 cura na safezone), `macro_dano` 160 (+8% de dano). UI em cartão terminal, não ícone de RPG.
- **Drivers** são desbloqueios permanentes, salvos em arquivo local, gastos no mesmo servidor; liberam conteúdo para próximas playthroughs. Escopo fase 1: backup + Bytes + 3–5 Patches + 2–3 Drivers.

### 4.5 Morte, safezone e soft locks
- Morrer na sala de risco volta ao início daquela sala (inimigos e pendrives resetam); morrer no chefe volta à porta da arena, menos de 2 s, sem cutscene. Pendrives já pegos/aplicados na run não somem na morte do chefe; morrer antes de sair da sala perde o que ainda não foi pego.
- Safezone sem inimigos: recupera cura, ponto de respawn da região, bancada para equipar uma habilidade, servidor de backup (Bytes → Patches/Drivers), mostra escola/níveis/Bytes e mapa mental de atalhos. Morrer no chefe volta à safezone mais próxima da arena (ou ao fogão da porta).
- Rota linear 5.3 com bloqueios diegéticos: equipamento/bandeiras tombadas abrem o lab após LuanEvil; carteiras/cabos abrem o pátio após Renanligno; racks/cabeamento abrem os servidores após Balarrals; dados corrompidos se desfazem após Marlombólico; a porta abre após a Amandaconda. Em 5.2 o campus era aberto e os chefes-base eram opcionais; 5.3 torna a ordem obrigatória e as arenas dimensionais.

### 4.6 Inimigos comuns e justiça
- **Chatana:** barulho insuportável, não é ameaça sozinha — embaralha a tela, abafa o áudio dos outros e tira a referência auditiva. Ensina priorização: mate a Chatana primeiro.
- **Portara:** muro ambulante lento e resistente, não pode ser atordoada; investida telegrafada que esmaga se acertar. Frequentemente a resposta certa é passar, não farmar. Ensina que nem todo inimigo se resolve batendo.
- **Net:** antena que gira e ataca de longe, marca o jogador com sinal; enquanto marcado, dano contínuo e os outros sabem onde você está. Ensina cobertura e fechar distância.
- Justiça: todo ataque tem telegrafia visível, nenhum muda de direção depois de começar, todo combo tem janela real de punição, e a distância/proximidade não são salvamento absoluto.

---

## 5. Progressão

- **Camadas:** escola (escolhida uma vez) + pendrive (várias vezes). Sem inventário, sem árvore de talento, sem loja.
- **Rota:** tutorial/recepção → LuanEvil → Renanligno → Balarrals → Marlombólico → Amandaconda. Entre eles, exploração, inimigos comuns, pendrives, Bytes e safezones; não dá para pular um chefe.
- **Recompensas:** cada chefe-base rouba a marca do amigo e vira habilidade jogável; equipe uma por vez na safezone, as outras ficam desbloqueadas para trocar entre lutas. Marlombólico não entrega habilidade (abre o caminho); a Amandaconda entrega o final.
- **Escala:** 1–2 pendrives por sala de risco; 3–5 Patches e 2–3 Drivers no escopo mínimo; catálogo maior depois. O esforço de produção vai para a Amandaconda, não para os minichefes.
- **Dificuldade:** espaço → ritmo → duelo puro → caos → chefe de duas fases. Nenhuma lição se repete, e a última luta ainda exige esquivar.
- **5.2 vs 5.3:** 5.2 é campus aberto, chefes-base opcionais e liberdade com punição; 5.3 é linear, com arenas dimensionais, bloqueios físicos e narrativa reativa. Para a entrega, use 5.3.

---

## 6. O que reaproveitar no Godot

### 6.1 Já existe em `AmandacondaGodot`
- Godot 4.7.2, protótipo em terceira pessoa/greybox, com 10 GLBs rigados e 8 clips Mixamo (idle/walk/run/light_attack/heavy_attack/roll_dodge/hit_reaction/death), AnimationTree/BlendSpace e testes headless: movimento 21/21, combate 44/44, animação 40/40, ossos 11/11, campus 24/24 (381 bodies, 477.867 tris). O README/ESTADO registram também a camada Mixamo (15 clips/775 tracks/44 transições) e correções de retarget/roll/lock-on.
- O projeto já tem `data/balance.json` (versão enxuta, 1.362 bytes). O `balance.json` completo de 5.3 (5.428 bytes) é a referência mais rica para portar números.
- O `_from_godot_roster` traz 10 GLBs rigados (Player, Chatana, Marlombolico, Renanligno, Joaosias, Balarrals, Amandaconda, Portara, LuanEvil, Net) e os concept/env usados neste painel. Amandaconda é o único com ossos Tripo (precisa de mapeamento manual); os inimigos comuns são objetos de propósito, sem esqueleto/caminhada.

### 6.2 Reusar como fonte de verdade
- `dados/balance.json` para tempos, dano, vigor, rolamento, drops, patches e mapa de risco; `dados/sprites.json` para canvas, hitbox, animações e durações. Não copie código do Pygame nem a lógica Python do editor Unreal: o README do Godot diz explicitamente que não copia código dos protótipos.
- `docs/ARTE.md` + `dados/paleta.gpl` para a paleta e as regras de sprite; `DIRECAO_DE_ARTE.md` do Godot para iluminação/noite/neblina/luzes práticas, escala, materiais PBR, câmera e proibições (sem toon/outline/cores primárias saturadas).
- `_from_godot_roster/assets/reference/concept` e `.../env` para arenas e personagens; `imagens/ui/menu-bg.png` para UI; as folhas de `imagens/sprites/` para prototipagem 2D/UI; retratos e texturas para cartões de chefe e material do Player.

### 6.3 Reusar de design
- Rota linear e tabela de soft locks do 5.3; lições/habilidades dos chefes; arenas dimensionais a partir dos concept de cenário; regras de justiça e as duas fases da Amandaconda; as 22 falas do narrador (keys/status/text) e o aviso de redistribuição.
- Ordem de produção do `ROADMAP-unreal.md`: rota/leitura do mundo → dimensões/arenas → combate/animação/VFX → narrador/narrativa ambiental → áudio → acessibilidade/instalação. No Godot, comece pela rota e uma arena, depois combate, depois chefe, depois narração/áudio.
- A Amandaconda é bípede com cauda longa presa atrás (animada por física/spline), não lâmia; a lâmia fica só na arte promocional/título/cena da porta. Majoritariamente humana, com traços obrigatórios: óculos redondos com corrente, batom vermelho, cabelo ondulado claro até o ombro, tatuagem no antebraço, crachá de TI e expressão de quem não está nem aí.

### 6.4 O que não reaproveitar / riscos
- Não reaproveite código Pygame, lógica Python dependente do editor Unreal, caches, `.blend`/`.glb`/`.fbx` de origem ou o `_download` com zips/HTML. Modelos 3D e animações próprias estão fora de escopo: tudo de biblioteca gratuita.
- Riscos: escopo grande para 8 semanas sozinho; combate precisa ser testado contra a tabela de números antes de arte; pixel/3D pode engolir o cronograma; Amandaconda com ossos Tripo e clipes de pulo/queda/rolamento ainda são pendências no protótipo; a voz Edge TTS precisa de revisão de termos antes de redistribuir; não existe pacote standalone Unreal (a lógica Python depende do editor).

---

## 7. Pendências e riscos

- `NUMEROS.md` é um modelo de medição, não um balanceamento final: a maior parte das células está vazia. Falta medir no Pygame (ou no protótipo) e preencher Pygame/Unreal, sobretudo preparação, janela de acerto e recuperação de cada ataque.
- `balance.json` traz números completos só do Balarrals; os outros chefes e as fases 2 precisam de dados novos.
- O protótipo Godot ainda não tem chefes, áudio/narrador, arte final nem clipes de pulo/queda/rolamento (pulo procedural/roll_dodge); Amandaconda com ossos Tripo precisa de mapeamento e LuanEvil tem checagem de braços pendente.
- O roadmap Unreal cita 27 testes focados e 36 assets de áudio, mas também diz que não há pacote standalone e que a lógica Python depende do editor. Validar builds empacotadas e benchmarks continua aberto.
- Redistribuição da voz sintetizada: revisar os termos do serviço Edge TTS antes de publicar/distribuir.

---

## 8. Proveniência, integridade e exclusões

- Inventário: 4.869 linhas de dados, 3 projetos. Fontes usadas: `Desktop/Amandaconda` (5.3, Pygame/design) e `Documents/amandaconda` (5.2/Godot-UE e assets), além do `_from_godot_roster` antigo dentro do projeto Godot e do protótipo `AmandacondaGodot`.
- Cópias: `shutil.copy2` + verificação de tamanho e SHA-256 para cada arquivo. Todos os arquivos copiados passaram na verificação; os originais permanecem intocados. A única remoção foi a duplicata de imagem criada no pacote, não um original.
- Duplicata removida: `cena-da-porta-v2.png` era byte-identico a `menu-bg.png`; ficou uma cópia em `imagens/ui/` e saiu a duplicata de `imagens/cenario/`. O original em `docs/arte` não foi alterado.
- Excluído do pacote: `.venv`, `.git`, `Library`, caches, `_download` (zips/HTML), `.blend`/`.glb`/`.fbx`/`.obj`/`.mtl` (binários de modelo), `.import`, frames de animação repetidos e os 8 arquivos soltos do `Downloads`. Também não foram copiados o manifesto de áudio do jogo (`assets/audio/game/manifest.json`) nem documentos não solicitados.
- Limites: 60 arquivos de imagem / 58,57 MB (limite ~200 MB); 22 WAVs / 7,36 MB (limite 50 MB). O conteúdo do painel é 97 arquivos / 66,06 MB antes deste arquivo.

---

## 9. Fechamento

- Conteúdo: 97 arquivos (96 cópias verificadas + `INDEX.md` do narrador), 66.063.578 bytes (66,06 MB).
- Este `PAINEL.md`: 33.258 bytes (33,26 KB).
- Total do painel: 98 arquivos, 66.096.836 bytes (66,10 MB).
