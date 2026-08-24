# Генерация уровня кодом (task6, Phase 1)

## Архитектура генерации

Жёсткое разделение: **pure logic** не вызывает движок, **engine glue** применяет результат.

| Файл | Роль |
|------|------|
| `demo_level/generator/level_layout.gd` | `LevelLayout`, pure logic: `static generate(seed_value: int) -> Dictionary`. Считает клетки (роль → `Array[Vector3i]`), комнаты, маркеры. Воспроизводим по сиду, тестируется headless. |
| `demo_level/generator/level_builder.gd` | `LevelBuilder`, engine glue: `static build(grid: GridMap, layout: Dictionary)` — `grid.clear()` + `set_cell_item` по ролям. |
| `demo_level/level_test.tscn` | Тестовая сцена: `LevelGrid` (GridMap 1×1×1, `gridmap_basic.tres`), `WorldEnvironment`+sky, `Sun`, инстанс игрока `Player`. |
| `demo_level/generator/level_test.gd` | `@tool`-раннер: `@export seed_value` для live-регенерации в editor'е. Генерит, строит, ставит игрока, печатает статистику. Mesh-swap трюк для viewport. |

## Формат layout (Dictionary)

- `seed` — сид генерации.
- `num_floors` — случайное число 2–4.
- `cells` — `{ "floor": [], "wall": [], "ceiling": [], "pillar": [], "stair": [], "stair_rev": [] }` (Array[Vector3i]).
- `rooms` — массив `{ "type": "prison_cell", "level": int, "rect": Rect2i, "entrance": Vector3i }`.
- `exit` — `Vector3i` (EXIT1=x0 или EXIT2=x23, z=12, на верхнем этаже).
- `player_start` — случайная комната первого этажа.

## Крестообразная тюрьма (cross-shaped prison)

```
     │ stair1 │     КОМНАТЫ 2-4 (полная ширина X)     │ stair4 │
─────┼────────┼────────────────────────────────────────┼────────┼─────
EXIT1│              коридор (полная ширина X)                  │EXIT2
─────┴────────┴────────────────────────────────────────┴────────┴─────
     │ stair2 │     КОМНАТЫ 2-4 (полная ширина X)     │ stair3 │
```

### Ключевые константы

- `CELL_HEIGHT = 4` (этаж = 4 клетки по Y).
- Тюрьма: X 0..23, Z 0..24.
- Коридор: Z 10..14 (5 клеток), стены на Z=9 и Z=15.
- Этажи: случайное число 2–4 (рандом при каждом seed).
- Комнаты на этаже: случайное число 2–4, равномерно делят ширину X. Комнаты above/below коридора.

### Подъездные марши (U-shaped pod'yezd)

Лестница в одном из 4 угловых позиций (случайно):
- **stair1** (top-left): x0=1, z=10, f1_rev=false (flight1 →+X), f2_rev=true (flight2 →−X)
- **stair2** (bottom-left): x0=1, z=10, f1_rev=false, f2_rev=true
- **stair3** (bottom-right): x0=19, z=10, f1_rev=true (flight1 →−X), f2_rev=false (flight2 →+X)
- **stair4** (top-right): x0=19, z=10, f1_rev=true, f2_rev=false

Каждый марш U-shaped: пролёт 1 (z-левая половина ширины лестницы) → площадка → пролёт 2 (z-правая половина). Проходит через все этажи непрерывно. `STAIR_WIDTH = 4`, `STAIR_FLIGHT_LEN = 4`, `LANDING_WIDTH = 4`. Над лестницей снимаются: пол и потолок на этаже+1 и этаже+2, а также стены во всём объёме лестницы (для прохода через наружные стены). Площадка выходит за пределы тюрьмы (PRISON_X1=23) — это **башня** (будущая локация, окна добавятся позже).

## Mesh-library IDs (`gridmap_basic.tres`)

| ID | Mesh | Использование |
|----|------|---------------|
| 1 | blockA01 | Стены, колонны |
| 12 | floorA01 | Пол |
| 13 | floorB | Потолок (плита) |
| 6 | rampB | Лестничный пролёт |

Ориентации лестницы: `22` = rampB вверх по +X, `16` = rampB вверх по −X.

## Ключевые факты физики GridMap

- **Коллизия клетки — всегда «bottom-origin» 0..1 по всем осям**, независимо от исходных координат меша item.
- `rampB` (item 6) в клетке `(x,y,z)` занимает `[x,x+1]×[y,y+1]`, поверхность — диагональ 45°.
- Ступенчатые блоки **не ходятся** стандартным `CharacterBody3D`+`move_and_slide`, пандусы 45° — ходятся (ниже `floor_max_angle` 50°).
- Потолок (item 13) перекрывает пол (item 12) в той же клетке — над лестницей снимаются клетки потолка для headroom.

## Запуск

- Визуально: открыть `demo_level/level_test.tscn` и нажать F5.
- Регенерация: менять `seed_value` в Inspector (если @tool работает).

## Статус (Phase 1)

Готово: крестообразная тюрьма (2–4 этажа, 2–4 комнаты/этаж, коридор, 2 выхода, 4 угловые лестницы U-shaped), builder, тестовая сцена, @tool-регенерация, headless-прогон.

Открытые детали для следующих фаз: двери/решётки камер, контент (враги, пикапы), подключение к `world_castle.tscn`, граф проходимости из GridMap + A* для ИИ.
