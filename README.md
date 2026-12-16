# Amandaconda — protótipo Godot 4

Greybox de combate soulslike em terceira pessoa. A fonte de design fica em
`../Amandaconda/docs` (somente leitura); este projeto não copia código do protótipo
Pygame nem do projeto Unreal.

## Rodar

- Godot 4.7.2 stable (build portátil em `Downloads/Godot_v4.7.2-stable_win64.exe`).
- Abrir `project.godot` no Godot, ou rodar:
  `Godot_v4.7.2-stable_win64.exe --path .`
- Verificação headless:
  `Godot_v4.7.2-stable_win64_console.exe --path . --headless --quit-after 120`

## Estado atual

Etapa 2: player em terceira pessoa (andar, correr, pular), câmera com mouse e
lock-on em alvos do grupo `enemy`. Ainda sem combate, HUD, IA de inimigo ou morte/respawn.

## Observações

- Não alterar `../Amandaconda` nem `D:\AmandacondaUE`.
- Áudio/assets são copiados do original apenas quando usados na etapa correspondente.
- Os números de combate estão em `data/balance.json` como ponto de partida; o
  balanceamento final é descoberto em playtest (NUMEROS.md).
