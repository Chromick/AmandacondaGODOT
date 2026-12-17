# Animações — pendentes de download (Mixamo)

Nenhum arquivo de animação existe hoje no projeto nem em `Downloads`.
Os GLB rigados trazem `Skeleton3D` + `Skin`, mas **0 animações** (a Tripo
grátis não exporta animação). Por isso não há AnimationPlayer/AnimationTree
nesta etapa e não foi criada animação procedural.

## O que baixar do Mixamo (grátis)

Formato: **FBX**, **30 fps**, **sem skin** (Without Skin / sem malha e sem
esqueleto de vínculo). Salvar exatamente com estes nomes em
`assets/animations/`:

| Arquivo esperado | Clip Mixamo | Uso |
| --- | --- | --- |
| `idle.fbx` | Idle | stand |
| `walk.fbx` | Walking (ou Walk) | caminhada |
| `run.fbx` | Running | corrida |
| `light_attack.fbx` | Light Attack | ataque leve |
| `heavy_attack.fbx` | Heavy Attack | ataque pesado |
| `roll_dodge.fbx` | Roll (ou Dodge) | esquiva/rolagem |
| `hit_reaction.fbx` | Hit Reaction (ou Reacting) | reação a dano |
| `death.fbx` | Death | morte |

Observações:

- Não usar keyframes reduzidos se a opção existir; manter 30 fps e todos os
  bones do clipe.
- Os nomes de bone esperados no Mixamo começam com `mixamorig:`; o retarget
  usa o BoneMap humanoide padrão do Godot.
- `Amandaconda.glb` tem esqueleto Tripo (`tripo__Root`, `bone_3`...), não
  `mixamorig:`; esse modelo precisa de mapeamento manual ou de um retarget
  específico, mesmo com os FBX do Mixamo.
- Enquanto os FBX não estiverem em `assets/animations/`, os Personagens
  ficam na pose de bind; não há animação procedural no lugar.
