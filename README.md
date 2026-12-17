# Amandaconda — protótipo Godot 4 (combate greybox + personagens rigados)

Soulslike 3D em terceira pessoa num campus à noite. Esta é a primeira entrega
jogável: combate greybox, personagens rigados em pose de bind, sem arte final,
sem áudio, sem animações (os FBX Mixamo estão pendentes) e sem as novas áreas.

A fonte de design fica em `../Amandaconda/docs` (somente leitura). Este projeto
não copia código do protótipo Pygame nem do projeto Unreal.

## Rodar

O projeto usa Godot 4.7.2 stable (build portátil em
`C:\Users\bruno\Downloads\Godot_v4.7.2-stable_win64\`).

- Partida: `..._win64.exe --path ...`
- Teste de combate (headless):
  `..._console.exe --path ... --headless -- --combat-test`
- Print/verificação visual: `..._win64.exe --path ... --write-movie visual.avi
  --fixed-fps 60 --quit-after 140 -- --visual-test`; depois:
  `ffmpeg -y -ss 1.6 -i visual.avi -frames:v 1 screenshots/rigged_models_static.png`.
  O print fica em `screenshots/rigged_models_static.png` (1280x720).

## Controles

- W/S: andar frente/trás (W afasta da câmera, S chega).
- A/D: lateral.
- Mouse: olhar.
- Shift: sprint (drena stamina).
- Espaço: esquiva/roll (i-frames 0.12–0.42 s, custo 25 de stamina).
- Tab ou botão 4 do mouse / roda do meio: lock-on no inimigo.
- J ou botão esquerdo: ataque leve (12 dano, 8 stamina).
- L ou botão direito: ataque pesado (28 dano, 20 stamina).

## O que está implementado

- Movimento em 3ª pessoa com câmera orbitante, lock-on, sprint, pulo, stamina
  (100), roll com i-frames e ataque leve/pesado com prep/active/recovery em
  `data/balance.json`, hitbox na frente e um acerto por golpe. O Player e a
  Chatana usam os GLB rigados (`assets/models/`) com colisão em cápsula
  separada, pivot Y 180, escala 1.7568/1.75 e offset Y 0 (bind com pé em
  Y=0). Sem animações (bind) até os FBX Mixamo; sem bob/lean procedural.
  Os outros 8 rigados estão copiados/importados, mas não usados nas cenas do
  protótipo.
- Inimigo de teste com IA de perseguição, telegraph vermelho, ataque em
  autorot, morte/reset e respawn do jogador no checkpoint.
- HUD de vida/stamina e barra do inimigo, atualizada pelo estado do
  player/enemy.
- Arena 40x40 em clima noturno (noite, névoa, luz direcional fraca, postes
  quentes).
- Teste de combate com 22 checks, escopado a `--combat-test`.

## Personagens rigados e animações

Os 10 GLB rigados foram copiados de `Downloads` para `assets/models/` com
hashes idênticos aos originais (nenhum original alterado) e importados.
Todos têm `Skeleton3D` + `Skin`; a malha está vinculada. A contagem de
Skeleton3D inclui ossos não vínculados à pele; a pele usa a contagem
esperada:

| Modelo | Skeleton3D | mixamorig | pele | Esperado |
| --- | --- | --- | --- | --- |
| Player_hoodie_old | 55 | 55 | 55 | 55 |
| Chatana | 54 | 54 | 54 | 54 |
| Marlombolico | 54 | 54 | 54 | 54 |
| Renanligno | 52 | 52 | 52 | 52 |
| Joaosias | 54 | 54 | 52 | 52 |
| Balarrals | 52 | 52 | 51 | 51 |
| Amandaconda | 51 | 0 (Tripo) | 51 | 51 |
| Portara | 51 | 51 | 49 | 49 |
| LuanEvil | 52 | 52 | 49 | 49 |
| Net | 51 | 51 | 36 | 36 |

Os Skeleton3D de Joaosias/Balarrals/Portara/LuanEvil/Net têm ossos
adicionais não vínculados à pele; a pele usa a contagem esperada.
Amandaconda é o único com nomes Tripo (`tripo__Root`...), não Mixamo;
precisa de mapeamento manual. Os GLB têm 0 animações.

Não há FBX/animações Mixamo no projeto nem em Downloads; `assets/animations/`
só tem o README com a lista de downloads. Por isso não há AnimationPlayer/
AnimationTree, não há animação procedural e o print atual está em pose de
bind. A próxima etapa é baixar os 8 FBX (30 fps, sem skin) com os nomes do
`assets/animations/README.md`, importar/retarget e montar a state machine.

## Verificação

- Teste de combate: `... -- --combat-test` -> 22/22 PASS, 0 FAIL. W_Z=-2.95,
  S_Z=0.05. Headless normal: exit 0, "Amandaconda — mundo carregado."
- Print: `screenshots/rigged_models_static.png` (1280x720). Mostra o Player
  e a Chatana rigados na arena, com o inimigo em telegraph e o HUD; está em
  pose de bind, NÃO animado, porque ainda não há FBX Mixamo. A verificação
  foi numérica (YAVG ~25.5; inimigo projetado em ~(640,491), jogador em
  ~(640,558)); o modelo de visão não estava disponível por créditos. Abra
  o PNG para a avaliação final. O print animado fica pendente dos clips.

## Estrutura

```
data/balance.json — balanceamento da partida.
scripts/player/player.gd — movimento/câmera/lock-on/stamina/ataques/roll.
scripts/enemies/test_target.gd — IA do inimigo de teste.
scripts/ui/hud.gd, scripts/core/{input_router,balance,checkpoint,main}.gd.
scenes/main.tscn, scenes/player/player.tscn, scenes/enemies/test_target.tscn,
scenes/core/checkpoint.tscn, scenes/ui/hud.tscn.
tests/combat_check.gd/.tscn (22 checks).
tests/visual_check.gd/.tscn (ferramenta do print, só com --visual-test).
assets/models/ — 10 personagens rigados + 3 cenários da etapa anterior.
assets/animations/README.md — lista de download (ainda vazia de FBX).
screenshots/rigged_models_static.png.
```

## Fora deste protótipo

- Arte final, áudio, os cinco chefes, narrativa, arenas em outras dimensões e
  balanceamento final (os números são pontos de partida).
- Nenhum áudio foi copiado. Os 10 GLB rigados foram copiados de Downloads
  (sem alterar os originais) e os 3 cenários da etapa anterior continuam em
  `assets/models`, sem instanciar em `main` nesta etapa. Os originais em
  `../Amandaconda` e `D:\AmandacondaUE` foram apenas lidos, nunca alterados.
