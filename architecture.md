# Arquitectura y Diagramas Adicionales

## Máquina de Estados del Juego

Este diagrama representa los estados de alto nivel del juego y las transiciones entre ellos.

```mermaid
stateDiagram-v2
    [*] --> Welcome: Inicio de la Aplicación

    state "Pantalla de Bienvenida" as Welcome {
        [*] --> EsperandoInput
        EsperandoInput --> [*]: Botón "Jugar" presionado
    }

    state "Jugando (Main Loop)" as Playing {
        [*] --> CargarNivel
        CargarNivel --> EnJuego: Nivel Instanciado
        
        state EnJuego {
            [*] --> PelotaEnMovimiento
            PelotaEnMovimiento --> PelotaPerdida: Cae al vacío
            PelotaPerdida --> RestarVida
            RestarVida --> ReiniciarPelota: Vidas > 0
            RestarVida --> GameOverState: Vidas == 0
            
            PelotaEnMovimiento --> BloqueDestruido: Colisión
            BloqueDestruido --> VerificarVictoria
            VerificarVictoria --> NivelCompletado: breakable_alive == 0
            VerificarVictoria --> PelotaEnMovimiento: breakable_alive > 0
        }
    }

    state "Game Over" as GameOverState {
        [*] --> MostrarMenu
        MostrarMenu --> Reiniciar: Botón "Repetir"
        MostrarMenu --> VolverAlMenu: Botón "MENÚ" (Web)
        MostrarMenu --> Salir: Botón "SALIR" (Escritorio)
    }

    Welcome --> Playing: signal start_game
    Playing --> GameOverState: Vidas agotadas
    Playing --> Playing: Siguiente Nivel
    Playing --> Welcome: Todos los niveles completados
    Reiniciar --> Playing: signal repeat_level
    VolverAlMenu --> Welcome: return_to_welcome()
    Salir --> [*]: Quit Application
```

> **Nota (Web):** en la exportación Web no existe la acción de "salir". `SceneTree.quit()` detiene el motor, pero la pestaña sigue abierta y el canvas queda congelado, así que haría falta recargar la página. Por eso `Main._on_game_over_exit_game()` consulta `OS.has_feature("web")`: en Web vuelve a la pantalla de bienvenida con `return_to_welcome()` (reinicia vidas, puntuación, índice de nivel y estado de Game Over) y en escritorio cierra la aplicación con `get_tree().quit(0)`.

## Árbol de Escenas (Scene Tree)

Estructura jerárquica de los nodos en tiempo de ejecución.

```mermaid
graph TD
    Root[root (Window)]
    Main[Main (Node)]
    
    subgraph UI_Layer
        Welcome[Welcome (Control)]
        UI[UI_Points (Control)]
        GameOver[GameOver (Control)]
    end
    
    subgraph Dynamic_Level
        Level[Current Level (Node2D)]
        Background[Background (Node2D)]
        Player[Player (CharacterBody2D)]
        Ball[Ball (CharacterBody2D)]
        TileMapLayer[TileMapLayer (TileMapLayer)]
        Block1[Block (StaticBody2D)]
        Block2[HardBlock (StaticBody2D)]
        BlockN[UnbreakableBlock... (StaticBody2D)]
    end

    Root --> Main
    Main --> Welcome
    Main --> UI
    Main --> GameOver
    Main --> Level
    
    Level --> Background
    Level --> Player
    Level --> Ball
    Level --> TileMapLayer
    TileMapLayer --> Block1
    TileMapLayer --> Block2
    TileMapLayer --> BlockN
```

## Flujo de Navegación de Pantallas

```mermaid
graph LR
    Start((Inicio)) --> WelcomeScreen[Pantalla Bienvenida]
    
    WelcomeScreen -- "Jugar" --> GameScreen[Pantalla de Juego]
    
    GameScreen -- "Perder todas las vidas" --> GameOverScreen[Pantalla Game Over]
    GameScreen -- "Completar todos los niveles" --> WelcomeScreen
    
    GameOverScreen -- "Repetir" --> GameScreen
    GameOverScreen -- "Salir (escritorio)" --> End((Fin))
    GameOverScreen -- "Menú (web)" --> WelcomeScreen
```
