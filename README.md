# Sete Chaves de Aruanda

Roguelite de ação 2D em Godot 4.3. O documento de design (GDD v2) fica no projeto do Claude.

## Como rodar

1. Abra o Godot 4.3 (ou mais novo) e importe a pasta do repositório (`project.godot`).
2. Aperte F5. A cena inicial é `scenes/main.tscn`.

## Controles

| Ação | Teclado | Controle |
| --- | --- | --- |
| Mover | A / D ou setas | Analógico esquerdo ou direcional |
| Pular (segure para pular mais alto) | Espaço ou K | A |
| Atacar (aperte de novo para o combo) | J | X |
| Dash | Shift ou L | RB ou B |
| Reiniciar a sala | R | Select |

## Estado atual: etapa 1 do MVP (graybox)

- Movimento com aceleração, pulo de altura variável, coyote time e buffer de pulo.
- Dash com i-frames e 2 cargas que recarregam (búzios no HUD).
- Combo de 3 golpes com hitbox e hurtbox, hit stop, tremida de câmera e empurrão.
- Sala cinza com degrau, pilar e plataformas atravessáveis por baixo.
- Espinhos para testar os i-frames: atravesse com dash e não leva dano.
- Dois bonecos de treino que mostram o dano e recuperam a vida sozinhos.

Para ver as áreas de colisão, ligue **Depurar > Formas de Colisão Visíveis** no editor antes de rodar.

## Onde ajustar o "feel"

Selecione o nó `Player` em `scenes/main.tscn`. Velocidade, pulo, dash e vida aparecem no Inspector, separados por grupo. Os golpes do combo ficam na constante `COMBO` de `scripts/player/player.gd`.

## Estrutura

```
scenes/           main.tscn (sala de teste), player.tscn
scripts/autoload/ input_setup.gd (mapa de controles), juice.gd (hit stop e tremida)
scripts/player/   player.gd
scripts/combat/   hitbox.gd, hurtbox.gd
scripts/enemies/  training_dummy.gd
scripts/world/    spikes.gd
scripts/fx/       shake_camera.gd, damage_number.gd
scripts/ui/       hud.gd
```

Camadas de física: 1 mundo, 2 corpo do jogador, 3 corpo de inimigo, 4 hurtbox do jogador, 5 hurtbox de inimigo.
