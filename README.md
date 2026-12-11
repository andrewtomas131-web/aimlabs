# Aimlabs UE

Entrenador de puntería en 3D inspirado en *Aim Lab*, hecho en **Godot 4.7** como proyecto universitario.
Tiene cuatro modos de juego, tres armas y récords por modo, y se puede jugar en el navegador.

**▶ Jugar en itch.io:** https://panteve.itch.io/aimlabs-ue

![Aimlabs UE](assets/player/Aimlabs_Thumbnail-1024x576.png)

---

## Modos de juego

| Modo | Arma | Descripción |
|------|------|-------------|
| **Normal** | Pistola | Objetivos estáticos que aparecen en posiciones aleatorias dentro de una sala. Entre más rápido les des, más puntos. |
| **Enemigos** | Pistola | Objetivos que se mueven, en un mapa de calle. |
| **Vida** | AK-47 | Enemigos en movimiento con barra de vida, que necesitan varios impactos. |
| **Seguimiento** | Minigun | Un objetivo errático que cambia de dirección todo el tiempo. Premia mantener la mira encima sin fallar (*tracking*). |

### Puntuación

- Los objetivos **más pequeños** valen más.
- Si eliminas un objetivo rápido ganas hasta **×2**. El multiplicador baja con el tiempo que el objetivo lleva vivo, hasta un mínimo de ×0.5.
- En **Seguimiento** cada impacto suma, y los impactos seguidos sin fallar suben un multiplicador de consistencia (hasta ×2).
- El mejor puntaje de cada modo se guarda localmente y se ve en el menú de modos.

## Controles

| Tecla | Acción |
|-------|--------|
| Mouse | Mirar |
| Clic izquierdo | Disparar |
| `W` `A` `S` `D` | Moverse (solo en algunos modos) |
| `Espacio` | Saltar |
| `F` | Inspeccionar arma |
| `P` / `Esc` | Menú de pausa |

La sensibilidad del mouse y la pantalla completa se ajustan en **Configuración**, desde el menú principal o desde la pausa.

### Interfaz en partida

- **HUD superior:** puntos (con tu récord del modo), precisión (verde, amarilla o roja según qué tan bien vas) y racha de aciertos seguidos.
- **Feedback al acertar:** marca en X en el centro, "+puntos" flotante y aviso de **¡NUEVO RÉCORD!** cuando superas tu mejor puntaje.
- **Pausa:** resumen de la partida con puntos, precisión, aciertos/disparos, mejor racha y récord del modo.

---

## Cómo correr el proyecto

1. Instala **[Godot 4.7](https://godotengine.org/download)** (la versión estándar, no la de .NET).
2. Clona el repositorio:
   ```bash
   git clone https://github.com/andrewtomas131-web/aimlabs
   ```
3. Abre Godot, dale a **Importar**, selecciona `project.godot` y espera la primera importación de assets (puede tardar unos minutos).
4. Presiona **F5** para jugar desde el menú principal.

### Exportar para Web

El proyecto ya trae el preset `Aimlabs_ue` para Web:

1. En Godot ve a **Proyecto → Exportar** e instala las plantillas de exportación si te las pide.
2. Selecciona el preset `Aimlabs_ue` y exporta. La salida va a `../aimlabs_exportacion/index.html`.
3. Comprime el contenido de esa carpeta en un `.zip` y súbelo a itch.io como juego HTML.

> El renderizador es **GL Compatibility** (WebGL 2) para que funcione en la mayoría de navegadores.

---

## Estructura del proyecto

```
aimlabs/
├── assets/
│   ├── audio/        # Efectos de sonido (disparos, impactos, UI)
│   ├── maps/         # Mapas 3D (.glb)
│   ├── platform/     # Plataformas de los escenarios
│   ├── player/       # Modelos de armas e imágenes del menú
│   └── textures/
├── scenes/
│   ├── enemys/       # Objetivos, barra de vida y spawners
│   ├── modes/        # Una escena por modo de juego
│   ├── players/      # Jugador con cada arma (pistola, AK-47, minigun)
│   └── ui/           # Menú principal, pantalla de carga, configuración
└── scripts/
    ├── gameplay/     # Jugador, armas, enemigos y spawners
    ├── general/      # Autoloads (audio, estadísticas, ajustes) y luces
    └── ui/           # Lógica de menús, HUD, mira y pausa
```

### Autoloads

| Nombre | Script | Para qué sirve |
|--------|--------|----------------|
| `Estadisticas` | `scripts/general/estadisticas.gd` | Puntaje, aciertos, precisión y récords por modo |
| `GameSettings` | `scripts/general/game_settings.gd` | Sensibilidad, pantalla completa y escena a cargar |
| `AudioManager` | `scripts/general/audio_manager.gd` | Pool de voces y variaciones aleatorias de los sonidos |

### Notas técnicas

- **HUD único:** `scenes/ui/hud.tscn` se instancia en los tres jugadores y se construye por código en `hud_juego.gd`, así un cambio aplica a todas las armas. Escucha las señales `stats_changed`, `acierto_registrado` y `fallo_registrado` de `Estadisticas`.
- **Herencia de enemigos:** `enemy.tscn` / `enemy.gd` es la base. `enemy_movement`, `enemy_vida` y `enemy_erratico` heredan de ella y solo cambian el movimiento, la vida o la puntuación.
- **Pantalla de carga:** las escenas se cargan en segundo plano con `ResourceLoader.load_threaded_request`, y la barra muestra el progreso real.
- **Precarga de partículas:** en Web los shaders se compilan la primera vez que se dibujan, así que la explosión de la primera bola congelaba el juego. Para evitarlo, la pantalla de carga monta el modo de juego por debajo, emite las partículas una vez frente a la cámara y se quita cuando ya están compiladas. Si agregas un efecto de partículas nuevo, añade su escena a `escenas_con_particulas` en la pantalla de carga.
- **Física:** Jolt Physics.

---

## Equipo

- Andrés Chiquiza
- Diego Rojas
- César Martínez
- Felipe Morales
- Isaac Niño
