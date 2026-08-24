# Структура уровня и как его модифицировать

## Общая схема

Уровень — сборка из трёх слоёв:

| Слой | Где | Что это |
|------|-----|---------|
| Террейн | `NavigationRegion3D` → `Staging` (инстанс `stagingCSG.tscn`, ставится 2 раза) | Геометрия/архитектура |
| Контент | Прямо в `world_castle.tscn` | Игрок, пикапы, враги, интерактив, камеры |
| Окружение | Прямо в `world_castle.tscn` | Небо/туман, свет, музыка |

Главная сцена: `demo_level/world_castle.tscn` (текстовый .tscn, ~537 строк).
Террейн вынесен в отдельную библиотечную сцену `demo_level/stagingCSG.tscn` — оба инстанса в `world_castle.tscn` используют её.

## Террейн (`demo_level/stagingCSG.tscn`)

| Узел | Назначение |
|------|-----------|
| `CityGrid` | GridMap, ячейка 4×4 — крупные блоки |
| `LevelGrid` | GridMap, ячейка 1×1 — детали |
| `Node3D` | Декор: `RockMultiMesh`, `PlankMultimesh`, `OmniLight3D`, факелы `Lighting/Torch*` (`torch.tscn`) |

Общие ресурсы:
- Меш-библиотека: `demo_level/gridmap/gridmap_basic.tres` (меши из `tilemap_basic.glb`).
- Материалы: `demo_level/gridmap/gridmap_materials/`.

## Контент в `world_castle.tscn`

| Группа | Узлы |
|--------|------|
| Игрок | `PlayerCharacterBodySoulsBase` (инстанс `player_charbody3d.tscn`) |
| Пикапы | `BreadPickup` ×3, `Rock*` ×5 (rock.tscn, разные item_resource) |
| Камера | `AreaCam` (Area3D + Pivot + Camera3D, скрипт `cameras/area_cam/area_cam.gd`) |
| Враги | `Enemies/EnemyBase` ×10 + патрульные `Path3D`/`PathFollow3D` |
| Интерактив | `Interactables/`: `ChestObject*` ×4, `DoorObject*` ×2, `GateObject*` ×2, `LeverObject*` ×2, `Ladder*` ×5, `SpawnSite` |
| UI | `ControlCard` (подсказки управления) |
| Звук | `Music` (AudioStreamPlayer) |

## Как редактировать

- **Террейн:** открыть `stagingCSG.tscn`, кистью GridMap (`LevelGrid`/`CityGrid`) рисовать из меш-библиотеки. Правки библиотечной сцены применяются к обоим инстансам Staging.
- **Объекты:** открыть `world_castle.tscn`, в дереве сцены перемещать/дублировать/удалять узлы (позиции — `transform` узла).
- **Связи:** рычаг → ворота через `node_to_control` (NodePath); враг → цель через `default_target` (указывает на патрульные точки).
- **Окружение:** `WorldEnvironment` (sky/fog) и два `DirectionalLight3D` в главной сцене.
- **Вручную .tscn не править** — сетки клеток и данные GridMap хранятся как `PackedInt32Array`, редактируются только в редакторе.

## Важно: навигация врагов

При изменении террейна **перепечь** `NavigationMesh` (у `NavigationRegion3D` baked-меш `NavigationMesh_8axki` в начале файла): выделить `NavigationRegion3D` → кнопка Bake. Иначе враги пойдут по старым путям.

## Генерация уровня кодом (task6)

Идёт переход от ручной расстановки к генерации: `demo_level/generator/level_layout.gd` (pure logic) + `level_builder.gd` (engine glue), тестовая сцена `demo_level/level_test.tscn`.

### Крестообразная тюрьма (cross-shaped prison)

Генерируемый блок тюрьмы:

```
     │ stair1 │     КОМНАТЫ 2-4 (полная ширина X)     │ stair4 │
─────┼────────┼────────────────────────────────────────┼────────┼─────
EXIT1│              коридор (полная ширина X)                  │EXIT2
─────┴────────┴────────────────────────────────────────┴────────┴─────
     │ stair2 │     КОМНАТЫ 2-4 (полная ширина X)     │ stair3 │
```

- **Этажи:** случайное число 2–4.
- **Комнаты на этаже:** случайное число 2–4, равномерно делят всю ширину X (0–23). Комнаты с обеих сторон от коридора (верхние и нижние).
- **Коридор:** полная ширина X, Z 10–14 (5 клеток), стены на Z=9 и Z=15.
- **Выходы:** EXIT1 (лево, x=0) и EXIT2 (право, x=23) — строится один рандомно. Ведёт на поверхность (верхний этаж).
- **Лестница:** 4 позиции по углам (stair1–4), строится одна рандомно. U-shape: два пролёта + площадка, проходит через все этажи непрерывно. Пролёт 1 — на одну сторону от Z-середины, пролёт 2 — на другую. Нижний полёт идёт «внутрь коридора» (+X для левых, −X для правых). Над лестницей снимаются пол, потолок и стены (в том числе наружные).

### Файлы генератора

| Файл | Роль |
|------|------|
| `level_layout.gd` | Pure logic: `LevelLayout.generate(seed)` → `Dictionary` с ячейками, комнатами, выходом, стартом игрока |
| `level_builder.gd` | Engine glue: `LevelBuilder.build(grid, layout)` — рисует ячейки в GridMap |
| `level_test.gd` | `@tool`-сцена для тестирования в editor'е; `@export seed_value` для live-регенерации |

### Mesh-library IDs (`gridmap_basic.tres`)

| ID | Mesh | Использование |
|----|------|---------------|
| 1 | blockA01 | Стены, колонны |
| 12 | floorA01 | Пол |
| 13 | floorB | Потолок (плита) |
| 6 | rampB | Лестничный пролёт |

Ориентации лестницы: `22` = rampB вверх по +X, `16` = rampB вверх по −X.
