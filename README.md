# Introducción
Este es un juego realizado en Godot 4.7 como parte del proyecto del canal de youtube de Perezosoman. Durante diversos videos se hace un ejercicio didactico de desarrollo de un  juego simple en Godot. 



El juego es tosco y realizado como ejercicio de aprendizaje. 
Los videos puede verse en el canal : https://www.youtube.com/@perezosoman 
La solucion además despliega el juego en Itch.io : https://perezosoman.itch.io/simple-godot-arkanoid

![Screenshoot 1](docs/screenshoot-1.png)

## Versión de Godot

El proyecto se mantiene en **Godot 4.7** (validado con la versión `4.7.2-stable`):

- `project.godot` declara `config/features=PackedStringArray("4.7", "GL Compatibility")` y usa el renderizador *Compatibility*, para que el juego funcione también en la exportación Web.
- El preset de exportación `Web` de `export_presets.cfg` usa las opciones de la plataforma Web de 4.7, incluyendo *Progressive Web App*.
- El flujo de integración continua `.github/workflows/release-godot-4.7.2.yml` compila con la imagen `barichello/godot-ci:4.7.2`, sube el artefacto y publica en Itch.io con Butler.

## Comportamiento en la versión Web

El menú de Game Over se adapta a la plataforma, porque en Web `SceneTree.quit()` no puede cerrar la pestaña: el motor se detiene y el canvas queda congelado, obligando a recargar la página.

- **Escritorio:** el botón "SALIR" ejecuta `get_tree().quit(0)` y cierra la aplicación.
- **Web:** el mismo botón se muestra como "MENÚ" y ejecuta `Main.return_to_welcome()`, que vuelve a la pantalla de bienvenida reiniciando vidas, puntuación, índice de nivel y el estado de Game Over, sin recargar la página.

La decisión vive en `Main._on_game_over_exit_game()` mediante `OS.has_feature("web")`, y el texto/icono del botón se ajustan en `GameOver._ready()`. En escritorio el comportamiento no cambia.

## Fin de nivel

Al destruir el último bloque rompible, `LevelBase` emite `next_level` y `Main` ya no carga el nivel siguiente de inmediato:

1. Espera 0.35 s (`Main.LAST_BLOCK_ANIMATION_DELAY`) para que termine la animación del bloque que ha caído.
2. Pausa el juego con `SceneTree.paused` y muestra `scenes/message_panel.tscn`: **"¡NIVEL COMPLETADO!"**, el nivel superado y una cuenta atrás.
3. La pantalla se declara con `process_mode = PROCESS_MODE_ALWAYS`, así que el contador y el fundido siguen avanzando con el árbol en pausa. La pelota y los efectos quedan congelados.
4. Al llegar a cero emite la señal `completed`; `Main` reanuda el juego, oculta el aviso y carga el nivel siguiente. En el último nivel el aviso dice "¡Último nivel superado!" y vuelve al menú.

La duración se ajusta con la propiedad exportada `duration` de cada instancia (`LevelCompleted` y `BallLost`, 3 s por defecto). `LevelBase._is_completed` garantiza que varios bloques destruidos en el mismo frame no emitan `next_level` dos veces, y `MessagePanel.hide_message()` detiene la cuenta atrás si la partida se reinicia o vuelve al menú durante la espera.

La pantalla usa la fuente por defecto del motor: `Arka_solid.ttf` tiene *kernings* muy negativos que solapan las palabras largas ("COMPLETADO", "SIGUIENTE").

## Bola perdida

Cuando la bola cae en la zona de muerte, `Background` emite `ball_lost`, `LevelBase` lo reenvía como `lost_life` y `Main` ya no repone la bola al instante:

1. Descuenta una vida: los corazones del HUD se actualizan en ese mismo momento.
2. Pausa el juego y muestra el mismo aviso reutilizable (`scenes/message_panel.tscn`) con **"¡BOLA PERDIDA!"**, las vidas que quedan y una cuenta atrás ("Siguiente bola en 3").
3. Al terminar, si quedan vidas reanuda el juego y llama a `LevelBase.start_new_game()`; si no quedan, muestra el Game Over (durante el aviso la cuenta atrás dice "Fin de la partida en 3").

`Main._is_waiting_ball` evita descontar dos vidas si se pierden dos bolas seguidas, y `start_game()` / `return_to_welcome()` cancelan el aviso. La duración se ajusta con `duration` en cada instancia.

```mermaid
sequenceDiagram
    participant Background
    participant Level as LevelBase
    participant Main
    participant Panel as MessagePanel
    participant Global

    Background->>Level: signal ball_lost
    Level->>Main: signal lost_life
    Main->>Global: lives -= 1
    Main->>Main: get_tree().paused = true
    Main->>Panel: show_message("¡BOLA PERDIDA!", vidas, "Siguiente bola")
    Note over Panel: cuenta atrás de 3 s
    Panel->>Main: signal completed
    alt Quedan vidas
        Main->>Level: start_new_game()
    else Sin vidas
        Main->>Main: show_game_over()
    end
```

## Efectos de impacto

Cada superficie que tiene efecto lleva un nodo **`ImpactEmitter`** (`scripts/fx/impact_emitter.gd`) con un recurso **`ImpactEffect`** (destello) y otro **`ImpactSound`** (sonido) asignados en el inspector. `Ball._emit_impact()` solo busca ese componente en el cuerpo golpeado (`ImpactEmitter.find_in()`) y le pasa el punto y la normal del choque: la pelota no conoce los tipos de cuerpo y no elige nada con `if`/`match`.

| Superficie | Recurso | Efecto |
| --- | --- | --- |
| Ladrillo normal | `resources/fx/brick_impact.tres` | Destello blanco azulado |
| Ladrillo duro | `resources/fx/hard_brick_impact.tres` | Destello ámbar con grietas |
| Pared | `resources/fx/wall_impact.tres` | Destello amarillo pequeño |
| Ladrillo irrompible | `resources/fx/unbreakable_impact.tres` | Chispas |
| Paleta | `resources/fx/player_impact.tres` | Pulso de energía cian |

`ImpactEffect` es un `Resource`: color, tamaño, duración y parámetros de forma se editan en el inspector y no duplican código. Hay dos implementaciones, `FlashImpact` (núcleo, aura, onda expansiva y estrella) y `SparksImpact` (abanico de chispas), que construyen su nodo visual con los shaders procedurales `shaders/impact_flash.gdshader` y `shaders/impact_sparks.gdshader` (mezcla aditiva, sin texturas ni partículas: funcionan en *Compatibility* y en la exportación Web). El efecto se cuelga del padre de la superficie, no del cuerpo, para sobrevivir a la destrucción del ladrillo, y se libera solo al terminar. Cada `ImpactEmitter` guarda su propio `cooldown_ms` (60 ms por defecto) para no apilar efectos si la pelota se queda pegada.

### Sonidos de impacto

Cada `ImpactEmitter` lleva además un recurso **`ImpactSound`** (`scripts/fx/impact_sound.gd`) con el audio, su volumen y una variación aleatoria de tono (±4–8 %) para que dos golpes seguidos no suenen idénticos. Cada golpe usa su propio `AudioStreamPlayer`, colgado del nivel igual que el destello, que se libera al terminar: los impactos se solapan sin cortarse y suenan aunque el ladrillo desaparezca.

| Superficie | Recurso | Sonido |
| --- | --- | --- |
| Ladrillo normal | `resources/fx/brick_sound.tres` | "tok" corto y brillante |
| Ladrillo duro | `resources/fx/hard_brick_sound.tres` | golpe grave con cascabeleo de grieta |
| Ladrillo irrompible | `resources/fx/unbreakable_sound.tres` | ping metálico (parciales inarmónicos) |
| Pared | `resources/fx/wall_sound.tres` | golpe seco y apagado |
| Paleta | `resources/fx/paddle_sound.tres` | "poc" redondo, algo más largo |

Los cinco `.wav` de `audio/` son procedurales, como los shaders, y se regeneran con:

```bash
python tools/generate_sfx.py
```

Después hay que abrir el editor (o ejecutar Godot en modo headless) para que importe los `.wav`. El script usa numpy, no depende de samples de terceros y deja a la vista las frecuencias, tiempos de caída y ruido de cada sonido para retocarlos.

El sonido comparte el `cooldown_ms` del efecto visual: un rebote repetido contra la misma superficie produce una sola pareja destello+sonido cada 60 ms.

### Para extenderlo

- **Otra variante visual:** duplica el `.tres` del efecto, cambia color/tamaño/duración y asígnalo.
- **Otro sonido:** duplica el `.tres` de sonido, cambia volumen, tono o `stream` y asígnalo.
- **Una forma nueva de efecto:** hereda de `ImpactEffect`, sobrescribe `_create_visual()` (y `_set_progress()` si no animas el uniform `progress`), crea un `.tres` de ese tipo y asígnalo al `ImpactEmitter`.
- **Una superficie nueva con efecto o sonido:** añádele un nodo con `impact_emitter.gd` y elige los recursos. Sin componente (o sin recursos asignados) no hay reacción.

## Laboratorio de shaders

`scenes/lab/shaders_lab.tscn` es una escena independiente (F6) para estudiar y programar los shaders sin jugar. Tiene tres pestañas:

- **Destello** y **Chispas:** cada efecto con una barra de tiempo de 0 a 100 % que escribe el uniform `progress`, dos uniforms de forma por efecto y un botón «Reproducir» que anima esa misma barra.
- **En vivo:** un panel con `@tool` que vigila `shaders/lab_scratch.gdshader` y lo recompila al guardarlo, tanto en el editor como con la partida en marcha. Muestra la hora y las líneas de la última recarga, tiene su propio `progress`, un botón «Recargar» y el interruptor «Auto»; con «Auto» apagado no toca el shader hasta que se pulsa «Recargar».

Los materiales de cada pestaña viven en la escena, así que sus uniforms se pueden retocar en el inspector. La propiedad `shader_path` del panel permite apuntar a cualquier otro `.gdshader` (por ejemplo `impact_flash.gdshader`) para editarlo en caliente sobre la partida. Si un cambio deja el shader sin compilar, la consola muestra el error con su línea.

# Documentación del Proyecto Arkanoid

Esta documentación detalla la estructura del proyecto, el flujo de carga de niveles y la interacción entre las escenas mediante señales.

## Diagrama de Clases

Este diagrama muestra las clases principales del proyecto, sus variables clave y métodos, así como las relaciones de herencia y composición.

```mermaid
classDiagram
    class Node {
        <<Built-in>>
    }
    class Node2D {
        <<Built-in>>
    }
    class Control {
        <<Built-in>>
    }
    class CharacterBody2D {
        <<Built-in>>
    }
    class StaticBody2D {
        <<Built-in>>
    }
    class TileMapLayer {
        <<Built-in>>
    }

    class Main {
        +Array[PackedScene] levels
        +LevelBase current_level
        +int current_level_index
        +bool is_game_over
        +start_game()
        +load_level()
        +show_game_over()
        +return_to_welcome()
        -_on_level_completed()
        -_on_level_completed_timeout()
        -_on_ball_lost_timeout()
        -_on_level_lost_life()
        -_on_level_increase_points()
        -_on_game_over_exit_game()
        -_on_game_over_repeat_level()
    }

    class LevelBase {
        <<Signal>> next_level
        <<Signal>> lost_life
        <<Signal>> increase_point
        +bool _is_completed
        +start_new_game()
        -_connect_blocks()
        -_on_block_block_was_hit()
        -_on_background_ball_lost()
    }

    class Block {
        <<Signal>> block_was_hit
        +bool _is_dead
        +hit()
        +destroy_me()
    }
    
    class HardBlock {
        +int hp
        +Color color_hit
        +hit()
    }
    
    class UnbreakableBlock {
        +hit()
    }

    class Ball {
        +Vector2 direction
        +float speed
        +_physics_process()
        -_emit_impact(collision)
    }

    class Player {
        +Vector2 target_position
        +update_target_position()
        +stop_player()
    }

    class ImpactEmitter {
        +ImpactEffect effect
        +int cooldown_ms
        +play(point, normal)
        +find_in(body)
    }

    class ImpactEffect {
        +Vector2 size
        +Color color
        +float duration
        +play(host, point, normal)
    }

    class ImpactSound {
        +AudioStream stream
        +float volume_db
        +float pitch_variation
        +play(host)
    }

    class FlashImpact {
    }

    class SparksImpact {
    }

    class Background {
        <<Signal>> ball_lost
    }

    class Welcome {
        <<Signal>> start_game
    }

    class GameOver {
        <<Signal>> exit_game
        <<Signal>> repeat_level
    }

    class MessagePanel {
        <<Signal>> completed
        +float duration
        +show_message(title, subtitle, next_step)
        +hide_message()
    }

    class Global {
        <<Signal>> score_changed
        <<Signal>> lives_changed
        +int score
        +int lives
    }

    class UI_Points {
        +update_score(new_score)
        +update_lives(new_lives)
    }

    Main --|> Node
    LevelBase --|> Node
    Block --|> StaticBody2D
    HardBlock --|> Block
    UnbreakableBlock --|> Block
    Ball --|> CharacterBody2D
    Player --|> CharacterBody2D
    ImpactEmitter --|> Node
    ImpactEffect --|> Resource
    ImpactSound --|> Resource
    FlashImpact --|> ImpactEffect
    SparksImpact --|> ImpactEffect
    Background --|> Node2D
    Welcome --|> Control
    GameOver --|> Control
    MessagePanel --|> Control
    Global --|> Node
    UI_Points --|> Control

    Main o-- LevelBase : Manages
    Main o-- Welcome : UI
    Main o-- GameOver : UI
    Main o-- MessagePanel : Avisos
    Main o-- UI_Points : HUD
    LevelBase o-- TileMapLayer : Contains
    LevelBase o-- Ball : Spawns
    LevelBase o-- Player : Contains
    LevelBase o-- Background : Contains
    Block o-- TileMapLayer : Placed via
    Block o-- ImpactEmitter : Tiene
    Player o-- ImpactEmitter : Tiene
    Background o-- ImpactEmitter : Tiene
    ImpactEmitter --> ImpactEffect : Usa
    ImpactEmitter --> ImpactSound : Usa
    Ball ..> ImpactEmitter : Busca en el cuerpo
```

## Diagrama de Secuencia: Flujo de Carga de Niveles

Este diagrama ilustra cómo se inicia el juego y cómo se gestiona la transición entre niveles desde el script `Main`.

```mermaid
sequenceDiagram
    actor User
    participant Welcome
    participant Main
    participant Level as LevelBase
    participant Completion as MessagePanel
    participant Global

    User->>Welcome: Click "Jugar"
    Welcome->>Main: signal start_game
    Main->>Main: start_game()
    Main->>Global: Reset lives & score
    Main->>Main: load_level()
    
    create participant NewLevel as Level Instance
    Main->>NewLevel: instantiate()
    Main->>NewLevel: connect signals (next_level, lost_life, increase_point)
    Main->>Main: add_child(NewLevel)
    
    loop Game Loop
        User->>NewLevel: Play Level
    end

    NewLevel->>Main: signal next_level (All blocks destroyed)
    Main->>Main: _on_level_completed()
    Note over Main: espera 0.35 s (fin de la animación del bloque)
    Main->>Main: get_tree().paused = true
    Main->>Completion: show_message("¡NIVEL COMPLETADO!", nivel, "Siguiente nivel")
    Note over Completion: cuenta atrás de 3 s (PROCESS_MODE_ALWAYS)
    Completion->>Main: signal completed
    Main->>Completion: hide_message()
    Main->>Main: get_tree().paused = false
    Main->>Main: current_level_index++
    Main->>Main: load_level()
    Main->>NewLevel: queue_free()
    
    alt More Levels Exist
        Main->>Main: Instantiate Next Level...
    else No More Levels
        Main->>Welcome: visible = true
        Main->>Main: Reset UI
    end
```

## Diagrama de Interacción y Señales

Este diagrama muestra las principales señales emitidas por los distintos nodos y quién las escucha, definiendo la arquitectura de eventos del juego.

```mermaid
graph TD
    subgraph UI
        Welcome[Welcome Scene]
        GameOver[GameOver Scene]
        MessagePanel[MessagePanel Scene]
    end

    subgraph Core
        Main[Main Script]
        Level[LevelBase Script]
    end

    subgraph GameObjects
        Block[Block Node]
        Background[Background Node]
    end

    %% Connections
    Welcome -- "signal start_game" --> Main
    GameOver -- "signal exit_game" --> Main
    GameOver -- "signal repeat_level" --> Main

    Level -- "signal next_level" --> Main
    MessagePanel -- "signal completed" --> Main
    Level -- "signal lost_life" --> Main
    Level -- "signal increase_point" --> Main

    Block -- "signal block_was_hit" --> Level
    Background -- "signal ball_lost" --> Level

    %% Descriptions
    Main -.->|Instantiates| Level
    Main -.->|Shows| MessagePanel
    Level -.->|Contains| Block
    Level -.->|Contains| Background
```
