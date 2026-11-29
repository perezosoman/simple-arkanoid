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
        -_on_level_lost_life()
        -_on_level_increase_points()
        -_on_game_over_exit_game()
        -_on_game_over_repeat_level()
    }

    class LevelBase {
        <<Signal>> next_level
        <<Signal>> lost_life
        <<Signal>> increase_point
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
    }

    class Player {
        +Vector2 target_position
        +update_target_position()
        +stop_player()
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
    Background --|> Node2D
    Welcome --|> Control
    GameOver --|> Control
    Global --|> Node
    UI_Points --|> Control

    Main o-- LevelBase : Manages
    Main o-- Welcome : UI
    Main o-- GameOver : UI
    Main o-- UI_Points : HUD
    LevelBase o-- TileMapLayer : Contains
    LevelBase o-- Ball : Spawns
    LevelBase o-- Player : Contains
    LevelBase o-- Background : Contains
    Block o-- TileMapLayer : Placed via
```

## Diagrama de Secuencia: Flujo de Carga de Niveles

Este diagrama ilustra cómo se inicia el juego y cómo se gestiona la transición entre niveles desde el script `Main`.

```mermaid
sequenceDiagram
    actor User
    participant Welcome
    participant Main
    participant Level as LevelBase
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
    Level -- "signal lost_life" --> Main
    Level -- "signal increase_point" --> Main

    Block -- "signal block_was_hit" --> Level
    Background -- "signal ball_lost" --> Level

    %% Descriptions
    Main -.->|Instantiates| Level
    Level -.->|Contains| Block
    Level -.->|Contains| Background
```
