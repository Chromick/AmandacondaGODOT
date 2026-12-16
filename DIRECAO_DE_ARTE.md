# Amandaconda — Direção de arte (Godot 4)

Status: vigente para todo o projeto. Se algo aqui conflitar com o GDD, o ARTE.md ou os
NUMEROS.md em `../Amandaconda/docs`, esses documentos mandam; esta página traduz a
intenção para execução em Godot.

## 1. A intenção

Soulslike realista em terceira pessoa numa universidade à noite que suspendeu e virou
limbo. O jogador deve sentir escala, frieza e solidão — e, nas poucas áreas iluminadas,
calor doméstico e perigo. Nada de visual de desenho animado: sem contorno cartoon, sem
toon shading, sem formas arredondadas e fofas, sem cores primárias saturadas.

A referência é o GDD §11: fundo quase preto, uma fonte de luz colorida forte e objetos
banais tratados com seriedade absoluta. Cadeira, balde, crachá, MacBook: tudo iluminado
como relíquia. O contraste entre o mundano e o épico é o estilo.

## 2. Iluminação

- **Noite total.** Céu/fundo quase preto, com um frio azulado muito dessaturado.
  Não usar céu azul vibrante nem gradientes coloridos.
- **Luz direcional fraca.** Lua/céu em azul-frio dessaturado (`#6E7F92` aprox.), energia
  0,5–0,9. Ângulo baixo para gerar sombras longas. Sombras ligadas, blur baixo (0,3–0,6)
  e alcance suficiente para a arena (~60–80 m).
- **Névoa.** `WorldEnvironment` com fog ativo, cor quase preta e fria, densidade alta
  perto do chão. A névoa deve ser visível e ainda deixar o caminho legível. Não apagar
  a navegação nem virar o cenário em uma mancha branca.
- **Luzes quentes de bico.** Lâmpadas, holofotes e vitrines em âmbar (`#FFD2A1` /
  `#C98A4B`), energia 2–6, alcance 8–16 m, sombras ligadas. São os únicos pontos claros
  da cena. Evite mais de 4–6 luzes ativas por vista por performance.
- **Ambiente muito baixo.** Luz ambiente fria e escura (energia 0,1–0,3) para não
  achatar a cena. O personagem pode ficar em semi-sombra; a leitura vem da silhueta e
  da luz ao redor, não de uma iluminação uniforme.
- **Exposição fixa.** Sem auto-exposure: ele pisca quando o jogador passa de um
  beco para uma área iluminada. Tonemapper AgX ou ACES, balanceamento fixo.
- **Post-process leve.** SSAO suave para contato, glow discreto em luzes/quemim, sem
  bloom forte, sem aberration cromática, sem vignette dramático. Grading: sombras
  frias, highlights quentes, saturação global 0,8–0,9.

## 3. Cor

Paleta de base (não é a paleta de pixel art do ARTE.md):

- Preto-quase-preto: `#07090C`
- Azul-petróleo escuro: `#0E1218`
- Cinza-azulado: `#1A2029`
- Cinza frio: `#2C3542`
- Metal/parede: `#6E7F92`
- Luz quente: `#FFD2A1`
- Âmbar profundo: `#8A5A32`
- Off-white: `#D8DCE0`

Cores de assinatura dos chefes (`LuanEvil` âmbar caramelo, `Renanligno` azul frio,
`Balarrals` prata de luar, `Marlombólico` verde de terminal, `Amandaconda` verde-
petróleo com âmbar) entram em **luz da arena, barra de vida e efeitos de golpe**, não
com preenchimento plano do modelo.

Nada de `#000` puro ou `#FFF` puro em ambiente. Use os tons acima.

## 4. Formas e proporções

- Referência humana: **1,75–1,85 m**. Cabeça cerca de 1/7 da altura; ombros cerca de
  1/4. Pescoço, ombros, cintura, joelhos e cotovelos com dobras e articulações
  plausíveis. Nada de esfera + cone.
- Inimigos: grossos/altos conforme o GDD, mas com anatomia plausível. A Portara é um
  muro, não um tanque de brinquedo. A Net é alta e fina. A Chatana é pequena e
  irritante.
- **Amandaconda:** majoritariamente humana. Escamas invadem em patches (um lado do
  rosto, têmporas, pescoço, antebraços), não cobrem o corpo todo. Cauda longa atrás,
  animada. A lâmia fica só na arte promocional/título/cena da porta.
- Nada de olhos grandes, boca de sorriso fofa, olhos demasiado brilhantes ou formas
  arredondadas como protagonista. Expressões: cansadas, tensas, cálidas.
- Objetos com escala real: porta 0,25 m de largura, banco 0,45 m, mesa 0,75 m, poste
  de luz 3,5–4,5 m. Nada flutuando sem justificativa.

## 5. Materiais e ambiente

- PBR, roughness 0,6–0,95. Metal só onde faz sentido (metal, peça tecnológica);
  specular baixo. Evite plástico brilhante e material cartoon.
- Asfalto úmido/escuro: albedo baixo, roughness 0,7–0,9, poças com reflexos fracos e
  escuros das lâmpadas. Concreto: roughness alta, albedo baixo. Tecido: roughness
  alta, sem brilho.
- Texturas sutis e repetidas, sem padrões chamativos. A noite esconde detalhe; a luz
  quente revela. Normal map só se adicionar forma, não ruído.
- Ambiente: prédios simples, janelas escuras com algumas acesas, grades, placas,
  lixeiras, bancas. Objetos banais com seriedade. Névoa no chão, poças, fumaça leve.
  Volumetric fog só onde a luz atravessa, com baixa densidade.

## 6. Câmera e legibilidade

- Terceira pessoa sobre o ombro: distância 3–4 m, altura 1,6–1,8 m, FOV 60–75°, com
  suavização. Sem câmera cinemática durante o combate.
- Câmera com colisão simples para não atravessar paredes. Lock-on mantém o aluno na
  parte central da tela, com leve desvio para o ombro.
- Telegraphs legíveis: pose de preparação + silhueta + luz/som. Nenhum ataque muda
  de direção depois de começar. A janela de punição depois do combo precisa ser visível
  no design, não só no número.
- HUD discreto, linguagem de terminal/instituição pública, sem cores arcadas. Barra
  do chefe na cor dele, fina e presente; HUD do jogador em cinza quente/âmbar.

## 7. Greybox — regras desta etapa

- Primitivas: caixas para paredes/chão, cilindros para postes, caixa/cápsula para
  personagens. Sem modelo final, sem textura final, sem animação final.
- Aplicar **agora** névoa, luz direcional fraca, luzes quentes de teste, roughness e
  escala. A pergunta do teste é se o clima e a leitura estão certos, não se a geometria
  é bonita.
- Arena legível: caminho claro, cobertura, desnível de altura, uma ou duas luzes
  quentes, névoa que não apaga a navegação.
- Personagem de placeholder deve ler como ~1,8 m comparado a porta/banco/poste. Um
  capsule é aceitável como proxy de colisão, mas com silhueta simples e sem olhos
  grandes ou sorriso.
- Não adicionar objetos redondos/fofos, cores vivas ou detalhe final antes do combate
  existir.

## 8. O que não fazer

- Não usar primárias vivas (vermelho, verde, azul cheio) em ambiente; só efeitos/HUD.
- Não usar toon shading, contorno/outline, visual anime ou cores de desenho animado.
- Não iluminar tudo; não usar névoa esbranquiçada; não usar auto-exposure.
- Não proporções chibi/cute; não formas arredondadas como protagonista.
- Não copiar estética MetaHuman/UE5 ainda: este é greybox, com luz e clima corretos.

## 9. Checklist antes de avançar de etapa

- [ ] A névoa é visível e não apaga o caminho.
- [ ] Sombras longas e direcionais estão visíveis.
- [ ] Existe contraste claro entre luz quente e sombra fria.
- [ ] O personagem lê como ~1,8 m contra referências de escala.
- [ ] Nenhuma cor de ambiente está saturada.
- [ ] O combate é legível sem arte final (telegraphs, flash de acerto, HUD).
