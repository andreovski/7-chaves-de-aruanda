# Sete Chaves de Aruanda

Roguelite de ação 2D em Godot 4.7. O documento de design (GDD v2) fica no projeto do Claude.

## Como rodar

1. Abra o Godot 4.7 (ou mais novo) e importe a pasta do repositório (`project.godot`).
2. Aperte F5. A cena inicial é `scenes/main.tscn`.

## Controles

| Ação | Teclado | Controle |
| --- | --- | --- |
| Mover | A / D ou setas | Analógico esquerdo ou direcional |
| Pular (segure para pular mais alto) | Espaço ou K | A |
| Atacar (aperte de novo para o combo) | J | X |
| Dash | Shift ou L | B |
| Skill 1 do secundário | U | Y |
| Skill 2 do secundário | O | RB |
| Curar (gasta uma carga) | H | LB |
| Suprema (com o círculo cheio) | I | RT |
| Trocar secundário | Tab | - |
| Debug: liberar Oxóssi / apagar progresso | F9 / F10 | - |
| Reiniciar a sala | R | Select |

## Escala

Resolução base 1280 x 720. A janela abre em 1920 x 1080 e a imagem estica para preencher qualquer tamanho de janela, mantendo a proporção. O corpo do Benedito tem 28 x 80 px, pensado para uma arte de cerca de 96 px. O HUD é desenhado num layout de 640 x 360 em escala 2x.

## Etapa 3 do MVP: inimigos e chefe

- **Alma Sofredora** (corpo a corpo): persegue, avisa com brilho vermelho e "!", e dá um bote.
- **Obsessor** (à distância): mantém distância e atira projéteis.
- **Voador**: paira acima do jogador e mergulha.
- **Obsessor da Calunga** (chefe, 700 de vida): investida, salto com onda de choque e rajada de projéteis. Abaixo de 50% de vida entra na fase 2 (mais rápido, onda dupla, rajada de 5).
- A arena tranca ao entrar e abre quando o chefe cai.
- Inimigos soltam **Axé** (contador no canto superior direito).
- A 1ª vitória salva a **chave** (`user://save.cfg`) e libera **Oxóssi** como 2º Orixá. Nas próximas vitórias o chefe dá Axé extra.
- Oxóssi só aparece no Tab depois de liberado. F9 libera direto, F10 apaga o progresso.

## Etapa 2 do MVP: Orixás e status

- **Omolu** como primário. Arma Xaxará: varreduras largas que aplicam **Contaminado** (2 de dano a cada 0,5 s por 4 s).
- Suprema **Levantar a Palha** (I): enche ao causar dano. Acerta todos os inimigos por perto, com dano dobrado em quem está contaminado.
- **Exu das Almas** no secundário: Estalo das Almas (U), um empurrão em volta de Benedito.
- **Oxóssi** para testar (Tab troca): Flecha do Caçador (U) aplica **Marcado**; Salto do Mato (O) pula para trás invulnerável.
- **Marcado**: o próximo golpe é crítico (dano dobrado). Se o alvo também estiver contaminado, solta uma explosão de peste que contamina quem está perto.
- **Contágio**: um inimigo que morre contaminado passa a tag para os vizinhos.
- **2 cargas de cura** (H), cada uma recupera 40% da vida.

Como testar a sinergia: com Oxóssi, bata com o Xaxará num boneco, atire a flecha nele e bata de novo.

## Etapa 1 do MVP (graybox)

- Movimento com aceleração, pulo de altura variável, coyote time e buffer de pulo.
- Dash com i-frames e 2 cargas que recarregam (búzios no HUD).
- Combo de 3 golpes com hitbox e hurtbox, hit stop, tremida de câmera e empurrão.
- Sala cinza com degrau, pilar e plataformas atravessáveis por baixo.
- Espinhos para testar os i-frames: atravesse com dash e não leva dano.
- Dois bonecos de treino que mostram o dano e recuperam a vida sozinhos.

Para ver as áreas de colisão, ligue **Depurar > Formas de Colisão Visíveis** no editor antes de rodar.

## Onde ajustar o "feel"

Selecione o nó `Player` em `scenes/main.tscn`. Velocidade, pulo, dash e vida aparecem no Inspector, separados por grupo. Os golpes do Xaxará e a suprema ficam em `scripts/orixas/omolu.gd`. As tags de status ficam em `scripts/combat/status_effects.gd`.

## Estrutura

```
scenes/           main.tscn (sala de teste), player.tscn
scripts/autoload/ input_setup.gd (mapa de controles), juice.gd (hit stop e tremida)
scripts/player/   player.gd
scripts/combat/   hitbox.gd, hurtbox.gd, projectile.gd, status_effects.gd
scripts/orixas/   omolu.gd (arma e suprema), secondary_orixa.gd, exu_das_almas.gd, oxossi.gd
scripts/enemies/  training_dummy.gd
scripts/world/    spikes.gd
scripts/fx/       shake_camera.gd, damage_number.gd
scripts/ui/       hud.gd
```

Camadas de física: 1 mundo, 2 corpo do jogador, 3 corpo de inimigo, 4 hurtbox do jogador, 5 hurtbox de inimigo.
