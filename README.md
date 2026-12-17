# Amandaconda — protótipo Godot 4 (combate greybox)

Soulslike 3D em terceira pessoa num campus à noite. Esta é a primeira entrega
jogável: combate greybox, sem arte final, sem áudio e sem as novas áreas.

A fonte de design fica em `../Amandaconda/docs` (somente leitura). Este projeto
não copia código do protótipo Pygame nem do projeto Unreal.

## Rodar

- Godot 4.7.2 stable, build portátil em
  `Downloads/Godot_v4.7.2-stable_win64.exe`.
- Abrir `project.godot` no Godot, ou:

```bat
"C:\Users\bruno\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "C:\Users\bruno\Desktop\AmandacondaGodot"
```

- Verificação headless do carregamento:

```bat
"C:\Users\bruno\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --path "C:\Users\bruno\Desktop\AmandacondaGodot" --headless --quit-after 60
```

- Teste automatizado de combate (22 checks). O nó `CombatCheck` está em `main`,
  mas fica inerte sem a flag:

```bat
"C:\Users\bruno\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --path "C:\Users\bruno\Desktop\AmandacondaGodot" --headless -- --combat-test
```

## Controles

- WASD: andar (relativo à câmera; W para longe, S para perto).
- Mouse: olhar a câmera.
- Shift: correr (gasta stamina).
- Espaço ou K: esquivar/rolar (i-frames, custa stamina).
- J ou botão esquerdo do mouse: ataque leve.
- L ou botão direito do mouse: ataque pesado.
- Tab ou botão do meio do mouse: lock-on/deslock no inimigo.

Não há pular, curar ou interagir nesta entrega.

## O que está implementado

- Movimento em 3ª pessoa, correr, câmera com mouse e lock-on com câmera/encaramento.
- Stamina de 100: gasta em correr, atacar e esquivar; regenera parado/andando
  após 0,8 s; sem stamina não ataca nem esquiva.
- Ataque leve e pesado com prep/active/recovery em `data/balance.json`, hitbox
  na frente do personagem, um acerto por golpe e uma arma placeholder que balanceia.
- Esquiva de 0,45 s com i-frames a partir de 0,12 s por 0,3 s.
- HUD: vida e vigor no canto inferior esquerdo; barra do inimigo no topo centro,
  oculta quando ele morre.
- Inimigo de teste: persegue, entra em telegraph (pausa + brilho/puddle vermelho),
  ataca com hitbox, recua e volta a perseguir; recebe dano, morre e é resetado
  quando o jogador morre.
- Morte do jogador: 2 s e respawn no checkpoint (origem), com vida/vigor cheios
  e inimigo resetado.
- Cenário greybox: chão, paredes/Postes, lua fria, luzes quentes, névoa e
  iluminação noturna; checkpoint com pad e luz quente.

## Verificação

- Teste automatizado: 22/22 PASS. Ele confirma, entre outros:
  - W leva Z de 0 para -2,95; S leva de -2,95 para 0,05 (movimento correto).
  - Lock-on no inimigo; telegraph do inimigo visível.
  - Ataque leve: 120 -> 108; pesado: 108 -> 80; inimigo morre.
  - HUD do inimigo sincronizado e oculto na morte.
  - Esquiva concede i-frames e bloqueia 12 de dano; expira depois.
  - Jogador morre, respawna em (0,0,0) com 100 de vida e o inimigo volta a 120.
  - Correr gasta 100 -> 92; regenera para 100 parado.
  - Sem stamina, ataque leve, ataque pesado e esquiva não iniciam.
- Print: `screenshots/combat_hud_enemy.png` (1280x720). Mostra as barras de HUD
  e o inimigo em telegraph (glow vermelho). A verificação foi numérica
  (mascara de pixels vermelhos, posição projetada do inimigo em ~ (640,500),
  luminância média ~36 e máximo ~200); o modelo de visão não estava disponível
  por créditos, então o print foi conferido por dados, não por inspeção visual
  automatizada. Abra o PNG para a avaliação final.
- Headless sem a flag de teste: exit 0, sem SCRIPT ERROR/ERROR.

## Estrutura

```
scenes/
  main.tscn
  player/player.tscn
  enemies/test_target.tscn
  core/checkpoint.tscn
  ui/hud.tscn
scripts/
  core/main.gd, input_router.gd, balance.gd, checkpoint.gd
  player/player.gd
  enemies/test_target.gd
  ui/hud.gd
tests/
  combat_check.gd/.tscn (21 checks)
  visual_check.gd/.tscn (ferramenta do print)
data/balance.json
screenshots/combat_hud_enemy.png
```

## Fora deste protótipo

- Arte final, áudio, os cinco chefes, narrativa, arenas em outras dimensões e
  balanceamento final. `NUMEROS.md` está em branco por design; os valores em
  `data/balance.json` são pontos de partida, não números finais.
- Nenhum áudio/asset foi copiado ainda; os originais em `../Amandaconda` e
  `D:\AmandacondaUE` foram apenas lidos, nunca alterados.
