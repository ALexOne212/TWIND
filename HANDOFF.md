# TWIND — передача эстафеты следующему ИИ/разработчику

> **Актуальный APK (0.1.0+16):** `releases/twind-v0.1.0+16-release.apk`, 93 308 777
> байт, SHA-256 `c8e3fe4dfba2f5c9b8b893e51c3fd11cbe8215ad50a37dbdd2386a7d2130471d`.
> Собран из `C:\dev\TWIND` с локальной конфигурацией, versionCode 16, пакет
> `app.rideon.mobile`, `MainActivity`, адаптивная иконка и подпись v2 проверены; на
> телефоне ещё не запускался. Отладочная подпись, не релиз для магазина.
> В +16 карта снова всегда открывается в тёмном векторном стиле OpenFreeMap (как в
> утверждённом макете); автопереход на старую растровую карту убран, при ошибке сети
> показываются честное сообщение и кнопка «Повторить». Полностью заменён логотип:
> наклонная оранжевая лента «W» на тёмной плитке; обновлены иконка Android (включая
> адаптивную), сплэш, логотип в приложении и файлы брендинга.
> В +15 стекло и свечение добавлены нижней панели/боковому меню, карточкам ленты,
> плашкам/карточкам райдеров и круглым кнопкам карты, карточкам чатов.

> **Важно про карту (+16):** пользователь прислал макет тёмной карты и сообщил, что
> после +15 карта снова выглядит как старая. Причина — автоматический откат из +14
> на растровую OSM при сбое предварительной проверки. В +16 проверка в Dart убрана,
> нативный MapLibre снова получает прямой URL тёмного стиля OpenFreeMap; при сбое
> загрузки показывается спиннер, затем честная ошибка с кнопкой «Повторить», без
> молчаливой подмены на старую карту. Причина чёрного экрана +13 по-прежнему не
> подтверждена без устройства/логов; нативный MapLibre виджетами не проверяется.

> **Жалоба на +12 (исправлялось в +13, +15 и +16):** карта не работает на телефоне,
> стекло и цвета незаметны, иконка старая. В +13 исправлено обрезанное свечение,
> добавлен заметный оттенок и фон страниц; в +15 стекло распространено на нижнюю
> панель, ленту, карту и чаты; в +16 заменены иконка и логотип. Часть вторичных
> экранов (гараж, места, голосовые комнаты, помощь и др.) ещё использует обычные
> поверхности. Адреса OpenFreeMap с компьютера отвечают 200; телефона для
> диагностики нет.

> **25.12.2026:** восстановлена предыдущая сессия OpenCode: пользователь подтвердил
> тёмный фон, стеклянные окна и настраиваемое оранжевое свечение по умолчанию.
> Общие карточки `TileCard` и `SwitchTile` переведены на `GlassPanel`; отдельные
> экраны и визуальная проверка ещё остаются. Analyze, 77 тестов, l10n и debug APK
> успешны. Реальные мотопересечения и серверное общение не реализованы.

> **Возобновление 25.12.2026:** актуальная копия — `C:\dev\TWIND`, а не
> более старая папка OneDrive. Настраиваемое стекло применено к карточкам чатов;
> остальные экраны ещё требуют оформления. Analyze, 77 тестов, l10n и debug APK
> прошли; на телефоне не проверено. Старые версии и файлы не удалялись.

> **Оформление:** добавлены сохраняемые настройки цвета/силы свечения, прозрачности,
> размытия и тона нижней панели; `GlassPanel` получил размытие и свечение. Это не
> полный редизайн всех экранов. Analyze, 77 тестов, l10n и debug APK прошли. Серверные
> мотопересечения, реальное общение и иконка телефона по-прежнему не реализованы.

> **25.12.2026:** начат согласованный редизайн. После входа карта, нижнее меню
> Карта/Общение/Профиль; чаты разделены на личные/сообщества, гараж доступен в
> профиле, запись поездки — на карте. Основные входы ИИ/квестов/достижений скрыты,
> данные не удалены. В +16 логотип и иконка телефона полностью заменены на
> наклонную оранжевую ленту «W» на тёмной плитке. Настройки стекла и реальные
> мотопересечения не реализованы. `flutter analyze`, тесты, l10n и release APK — успешно.

> Пользователь одобрил внешний вид векторной карты `+11`. После этого добавлены
> кнопки «+»/«−» на MAPS: analyze, 77 тестов, локализация и debug APK прошли;
> на телефоне кнопки не проверены, release `+11` не пересобран. Следующий этап —
> навигация и меню (`N-1…N-6`); на сегодня пользователь просил закончить работу.

> **Текущая работа:** проект скопирован из OneDrive в `C:\dev\TWIND`; исходная папка
> сохранена. Основная MAPS переведена на MapLibre/OpenFreeMap (тёмный и светлый стили),
> платные сервисы не подключались. Нативная карта и маркеры ещё не проверены на телефоне;
> flutter-тесты используют старую тестовую подложку и не проверяют MapLibre. JDK 21:
> `C:\Program Files\Eclipse Adoptium\jdk-21.0.13.10002-hotspot`.
> APK для проверки: `releases/twind-v0.1.0+11-release.apk`, versionCode 11,
> SHA-256 в соседнем файле; подпись v2 подтверждена, запуск на телефоне не проверен.

> **Последнее:** собран APK `0.1.0+10` с локальным Supabase-конфигом для проверки на
> телефоне: `releases/twind-v0.1.0+10-release.apk`, versionCode 10, пакет и
> `app.rideon.mobile.MainActivity` проверены. SHA-256 в `.sha256`. На устройстве
> ещё не запускался.

> **Последнее:** добавлены `supabase_flutter` и условная инициализация в `main.dart`,
> только HTTPS + anon key, при ошибке сохраняется локальный режим. Общая авторизация и
> общение не реализованы; проект не создан, SQL-черновики требуют проверки безопасности.
> Analyze, 76 тестов, l10n missing 0; debug-сборка упала с `AccessDeniedException`
> OneDrive в `mergeDebugResources`, новую сборку необходимо повторить.

> **Последнее:** пользователь разрешил только бесплатные сервисы. Реализованы удаление
> локального сообщения долгим нажатием и чата с подтверждением; это не удаление у
> собеседника. Analyze, 74 теста, локализация, debug APK — успешно. Серверное общение,
> общая регистрация, вложения, геотрансляция и push не готовы и не подключены.

> **Последнее дополнение:** кнопка «Пробки» честно сообщает об отсутствии сервиса,
> время маршрута помечено «Без учёта пробок», маршрут синий, индикатор видимости не
> обещает передачу на сервер. Яндекс MapKit имеет слой пробок, но бесплатная лицензия
> запрещает мониторинг транспорта — применимость к TWIND нужно уточнить. Supabase
> Free: 1 ГБ файлов, до 50 МБ на файл; проект не создан. Проверки: 73 теста, analyze,
> missing 0, debug APK собран; устройство, release и взаимодействие не проверены.

> **Новая работа:** пользователь одобрил переработку MAPS по присланным референсам,
> тёмная и светлая темы, пробки в России при подходящем источнике, RIDE без карты,
> затем реальные аккаунты/дружба/групповые и личные чаты с медиа, push и приватную
> трансляцию геопозиции. Начато: инвертирован фильтр тёмной карты, скорость GPS на
> MAPS с таймаутом, карта удалена из RIDE; визуальная переработка не завершена и на
> устройстве не проверена. Пробки и серверное общение не подключены. Сборка debug:
> `build/app/outputs/flutter-apk/app-debug.apk`; analyze чисто, 72 теста прошли.
> Не перечитывать весь проект перед каждой правкой — смотреть только нужные файлы.

> **Состояние на 24.12.2026:** версия `0.1.0+9`, новый APK/установщик собраны.
> Этот файл — краткая и честная картина «что сделано, что не сделано и где грабли».
> Он дополняет [`AGENTS.md`](AGENTS.md), [`ROADMAP.md`](ROADMAP.md) и
> [`CHECKLIST.md`](CHECKLIST.md), а не заменяет их.

## 0. Порядок входа в проект (обязательно)

1. Прочитать [`AGENTS.md`](AGENTS.md) — правила и ограничения проекта.
2. Прочитать этот файл — состояние, нюансы, чего не сделано.
3. Прочитать «Пульс» и «Следующие шаги» в [`ROADMAP.md`](ROADMAP.md).
4. Открыть статусы задач в [`CHECKLIST.md`](CHECKLIST.md).
5. Только потом читать код/историю (`docs/PROGRESS.md`, `docs/RELEASE_NOTES.md`,
   `docs/ARCHITECTURE.md` — по необходимости).

**Главное сейчас:** пользователь проверяет карту и нижнее меню `0.1.0+9` на своём Android-телефоне
(`C-10`). В среде сборки нет телефона и эмулятора, поэтому реальный запуск на устройстве
не проверялся. После подтверждения пользователем — этап **«Навигация по меню»**
(`N-1…N-6`), затем «Общение и мессенджер», «Лента новостей», «Уведомления».

---

## 1. Что за проект (паспорт)

| Параметр | Значение |
| --- | --- |
| Название / слоган | **TWIND** — «Больше, чем дорога.» / «Дорога начинается здесь.» |
| Пакет | `applicationId` / `namespace` / `AppConfig.appId` = `app.rideon.mobile` — **не менять без подтверждения** |
| База данных | SQLite `rideon.db` (sqflite), документы `settings`/`app`; **не переименовывать без подтверждения** |
| Версия | `0.1.0+9` (`versionCode 9`, `versionName 0.1.0`) |
| Платформы | Android (APK; minSdk 24, targetSdk 36); iOS-проект подготовлен, IPA не собран |
| Стек | Flutter 3.50.3 / Dart 3.14.3, Riverpod 3, GoRouter 18, `flutter_map` 8.4 + `latlong2`, `http`, `crypto`, geolocator, audioplayers; Windows-установщик — Inno Setup 6.7.3 |
| Карта | `flutter_map`: тайлы OpenStreetMap (`tile.openstreetmap.org`, резерв `tile.openstreetmap.de`), тёмный `ColorFiltered` только на `TileLayer` |
| Внешние данные | POI — Overpass API (3 зеркала), поиск — Nominatim, маршруты — OSRM (2 сервера); всё без API-ключей, запросы с устройства, `User-Agent: TWIND/0.1.0 (app.rideon.mobile)` |
| Серверные сервисы | Supabase, LiveKit, push, облачный ИИ — **не подключены**; в UI честный статус «не подключено». Есть SQL-миграции и edge-черновик в `supabase/` |
| Языки | Русский по умолчанию + английский; `tr('...')` в `lib/core/l10n/l10n.dart`, словарь `lib/core/l10n/en_strings.dart` — **1180 записей**, проверка `python tools/check_l10n.py` → `missing 0` |
| Внешний вид | Тёмный деловой UI, плоские поверхности, только векторные иконки, без эмодзи и фото-обложек; токены в `lib/core/theme/` |
| Тесты | **71 тест**: `logic_test.dart` — 18, `controller_test.dart` — 32, `map_services_test.dart` — 5, `widget_test.dart` — 16 |
| Git | Локальный репозиторий `main`, последний коммит `639e4f5`, тег `v0.1.0+6`; remote не создан. Бинарники `releases/*.apk` и `releases/*.exe` в git не входят (`.gitignore`) |

**Видимые названия TWIND сохранять:** `TWIND`, `TWIND HOME`, `TWIND MAPS`, `TWIND RIDE`,
`TWIND QUEST`, `TWIND VOICE`, `TWIND GARAGE`, `TWIND CREW`, `TWIND CLUBS`, `TWIND WAVE`,
`TWIND PROFILE`, `TWIND RECAP`, `TWIND AI`, `TWIND POINTS`, `TWIND EVENTS`, `TWIND PRO`,
`TWIND MUSIC`, `TWIND SOS`.

---

## 2. Что сделано в `0.1.0+6` (карта)

### Причина проблемы

Пользователь сообщил: «карта не работает, не ищет геолокацию, не строит маршруты и не
видит пользователя на карте». Диагностика показала:

1. **CARTO-тайлы** (`https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png`)
   отвечали HTTP 200, но отдавали не карту, а картинку-заглушку ~2 КБ
   «API KEY REQUIRED — carto.com/basemaps/apikey».
2. Главный экран карты не запрашивал геолокацию при открытии — только по кнопке;
   карта открывалась на Москве по умолчанию (`me.pos` = `kCityCenter`).
3. `LocationService.currentPosition()` возвращал `null` на любую ошибку без причины,
   без запроса разрешения и без запасного определения.
4. На главной карте не было построения маршрута — только слой сохранённых маршрутов.
5. `RideMap` некорректно применял `minZoom` как масштаб и перецентрировался на любое
   изменение `userPos`; атрибуция перекрывалась нижними панелями.
6. В конструкторе маршрутов «Старт от меня» ставил точку со сдвигом от центра Москвы,
   а не реальную позицию; у OSRM не было резервного сервера.

### Что изменено по файлам

- **`lib/widgets/ride_map.dart`**
  - Константы `kOsmTileUrl` = `https://tile.openstreetmap.org/{z}/{x}/{y}.png`,
    `kOsmFallbackTileUrl` = `https://tile.openstreetmap.de/{z}/{x}/{y}.png`,
    `kDarkMapFilter` (матрица тёмного стиля).
  - `TileLayer` получает `fallbackUrl`; `NetworkTileProvider(headers: …)` — **изменяемая
    map** (см. грабли ниже).
  - `ColorFiltered` с `kDarkMapFilter` оборачивает **только** `TileLayer`; маркеры, линии и
    синяя точка остаются яркими.
  - Атрибуция «© OpenStreetMap contributors» вынесена в `Positioned` с `attributionInsets`.
  - Явные параметры камеры: `focus`, `focusNonce`, `focusZoom`; `fitAll` + `bounds`;
    `minZoom`/`maxZoom` реально ограничивают зум; `interactive`, `darkTiles`, `onTapGeo`.
  - `didUpdateWidget` перецентровывает только при изменении `bounds`/`fitAll`/`focus`/
    `focusNonce` или при появлении `userPos` (не на каждое обновление позиции).
  - Синяя пульсирующая точка `_UserDot` рисуется только если `userPos != null`.
- **`lib/core/services/location_service.dart`**
  - `LocationFailure`: `serviceDisabled`, `permissionDenied`, `permissionDeniedForever`,
    `timeout`, `unavailable`.
  - `LocationResult.ok(pos, {stale})` / `LocationResult.failed(failure)`; `locate()`:
    проверка системного GPS → запрос разрешения → high → medium → свежая последняя
    известная позиция (≤30 мин, `stale: true`); любые исключения, включая
    `MissingPluginException`, → `failed(unavailable)` (мягкая деградация).
  - Сохранены `currentPosition()` и `positionStream()` для `TWIND RIDE` и помощи;
    добавлены `openLocationSettings()` и `openAppSettings()`.
  - `locationServiceProvider` — для DI и тестов.
- **`lib/core/services/routing_service.dart`**
  - `RouteResult { points, distanceKm, durationMin, onRoads }` и
    `RouteResult.estimate()` (прямая, спокойные 42 км/ч, `onRoads: false`).
  - Два сервера OSRM по очереди: `router.project-osrm.org/route/v1/driving/` и резерв
    `routing.openstreetmap.de/routed-car/route/v1/driving/`; таймаут 8 с, отбраковка
    битых ответов, кэш, прореживание до 24 точек.
  - DI через `RoutingService({this.client})` и `routingServiceProvider`.
- **`lib/features/map/map_screen.dart`**
  - Автолокация в `initState` post-frame (`_locate(silent: true)`).
  - `WidgetsBindingObserver`: при возврате приложения из настроек (`resumed`) запрос
    повторяется.
  - Статусы `_locating` / `_hasFix` / `_locFailure`; для каждой причины ошибки — своё
    сообщение; кнопки «Настройки» (открывает GPS или настройки приложения) и «Повторить».
  - **Синяя точка только после реального GPS-фикса** (`userPos: _hasFix ? state.me.pos : null`),
    чтобы при отказе в доступе не показывать ложную позицию на Москве.
  - После фикса: `setMyPosition`, фокус на райдере (зум 15.5), перезагрузка POI
    (`placesProvider.load(pos, force: true)`).
  - **Планировщик маршрута на карте:** чип «Маршрут» → «Старт от меня» (реальная позиция)
    / тап по карте (без фикса первый тап — старт, второй — финиш) / место из поиска →
    OSRM → полилиния и маркеры старта/финиша, `GeoBounds.fromPoints` + `fitAll`, панель с
    км/мин и бейджем «По дорогам OSRM» / «По прямой», «Повторить по дорогам OSRM»,
    «Сохранить» (`createRoute`, +20 XP), «В RIDE» (`setActiveRoute` → `/ride`),
    «Отмена»/сброс. Есть защита от гонок (`_routeRequestId`) и от слишком близких точек
    (<0.03 км).
  - Поиск места (Nominatim, bottom sheet `_MapSearchSheet`) — найденная точка становится
    финишем.
  - Подписи переключателя приватности «Я на карте» / «Только для меня»; атрибуция
    `bottom: 172` над нижними оверлеями.
- **`lib/features/routes/route_create_screen.dart`**
  - Автолокация при открытии (`_locateMe(silent: true)`), кнопка «Найти меня».
  - «Старт от меня» ставит реальную позицию, а не `offsetPoint(state.me.pos, 0.02, 0.02)`;
    если GPS не дал фикса — используется только ранее сохранённая реальная позиция, не
    `kCityCenter`.
  - `RideMap` с `focus`/`focusNonce`/`focusZoom: 14.5`, `bounds`/`fitAll` по
    `_roadPoints ?? _points`; убран фейковый маркер `me`; синяя точка только после
    реального фикса (`_meLocated`).
  - Сервисы через `locationServiceProvider` / `routingServiceProvider`.
- **`lib/core/l10n/en_strings.dart`** — +23 строки карты/геолокации, всего 1173 записи.
- **`test/map_services_test.dart`** — 5 новых юнит-тестов:
  `LocationService` fail-soft `unavailable` без плагина; `LocationResult`;
  `RoutingService` fallback на `routing.openstreetmap.de` с разбором; `null` + `estimate`
  при отказе всех серверов; отказ на битом ответе.
- **`test/widget_test.dart`** — 4 новых виджет-теста (всего в файле 15):
  `pumpTwind` получил `overrides`; добавлены `FakeLocationService` и `FakeRoutingService`;
  проверяются авто-локация/центрирование/OSM-тайлы+fallback+ColorFiltered+атрибуция;
  `permissionDeniedForever` → «Настройки»/«Повторить» → обновление позиции (и отсутствие
  синей точки без фикса); полный цикл «Маршрут» → «Старт от меня» → тап по карте
  `Offset(215, 470)` → «По дорогам OSRM» → «В RIDE» → маршрут сохранён/активен/
  `RideModeScreen`; авто-локация конструктора без сдвига старта.
- **Версия `0.1.0+6`** поднята в `pubspec.yaml`, `lib/core/config/app_config.dart`,
  `installer/rideon.iss` (AppBuild 6, VersionInfo 0.1.0.6, `TWIND-Setup-0.1.0+6`,
  `twind-v0.1.0+6-release.apk`), `installer/RideOnPhoneInstall.cs`,
  `tools/build_installer.ps1`.
- **Документы:** `CHECKLIST.md` (новые этапы «Карта», «Навигация по меню», «Общение и
  мессенджер», «Лента новостей», «Уведомления»), `ROADMAP.md`, `README.md`,
  `releases/README.md`, `installer/README.md`, `docs/RELEASE_NOTES.md`,
  `docs/PROGRESS.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN_SYSTEM.md`, `TODO.md`,
  `AGENTS.md`.

### Проверки `0.1.0+9`

| Проверка | Результат |
| --- | --- |
| `flutter analyze` | No issues found |
| `flutter test` | 71 тест, все прошли |
| `python tools/check_l10n.py` | `keys 1180 literals 1142 missing 0` |
| Живые запросы тайлов | `tile.openstreetmap.org` 200 image/png 33 888 байт; `tile.openstreetmap.de` 200 image/png 32 985 байт |
| Живые запросы OSRM | основной и резервный: 200, `code=Ok`, 337 точек, 6,99 км / 13,7 мин (тестовая пара в Москве); у зеркала был один транзиентный таймаут 20 с, затем 56–227 мс |
| APK | `releases/twind-v0.1.0+9-release.apk` — 59 107 179 байт (56,4 МБ), SHA-256 `b90914656e942bda5cdd5ebb5a253bbc9226c378b60896dcf64ec09e7d03cf9c` |
| `aapt2` / `classes.dex` | `package name='app.rideon.mobile' versionCode='8' versionName='0.1.0'`, label `TWIND`, `MainActivity`; класс `Lapp/rideon/mobile/MainActivity;` присутствует в `classes.dex`; ABI `arm64-v8a`, `armeabi-v7a`, `x86_64` |
| Установщик | `releases/TWIND-Setup-0.1.0+9.exe` — 25 681 594 байт (24,5 МБ), SHA-256 `fe7cd661edf0cd315842044c6247810f77f9645d69b000a65b479003c8610428` |
| Тихая установка/удаление | код 0; встроенный `twind.apk` совпал по SHA-256 с релизным; `README.md` внутри — версии `+9`; каталог после удаления удалён |
| Запуск на реальном Android | **не проверялся** — в среде сборки нет устройства/эмулятора; проверяет пользователь |

### Визуальная правка карты после `0.1.0+6`

Пользователь подтвердил, что карта работает, но попросил меньше визуального шума и более
схематичный вид. В `lib/widgets/ride_map.dart` фильтр `kDarkMapFilter` сделан
монохромным и малоконтрастным, добавлена графитовая полупрозрачная вуаль над тайлами.
Маршрут, маркеры и синяя точка не фильтруются. Правка покрыта виджет-тестом; новый вид
на реальном телефоне ещё не проверен. Release `0.1.0+7` собран: APK SHA-256
`9c09e2019032300f29214ef1e07135f35b5e2faef861471629794e2683616e43`, установщик SHA-256
`bc3dc0b2e989f33dc774a8cf9eb658c675a23a5a50647425c6b649514d99d97b`.

---

## 3. Чего НЕ сделано и честные ограничения

Это важно не потерять при передаче. Не выдавать желаемое за сделанное.

### Карта и геолокация

- [ ] **`C-10` — проверка на реальном телефоне пользователем.** Ни тайлы, ни разрешение
  геолокации, ни маршрут на живом устройстве ещё не подтверждены. Все проверки были
  статическими/тестовыми + живые HTTP-запросы с компьютера.
- [ ] **`C-11` — другие райдеры и пересечение на карте.** Позиции других людей не
  передаются и не отображаются: на карте только собственные данные и POI OpenStreetMap.
  Нужны серверная передача по согласию + TTL, `nearby_riders`, фильтры/кластеры (`P2-9`).
- [ ] **Live-слежение за собой.** Карта запрашивает позицию при открытии и по кнопке
  «Найти меня»/«Повторить», но не ведёт непрерывное обновление синей точки и камеры,
  пока пользователь едет (используется разовый фикс, а не `positionStream()`).
- [ ] **`C-13` — ведение по маршруту.** Нет пошаговых подсказок, камеры «за райдером»,
  звука/вибрации, перестроения при уходе с маршрута. `TWIND RIDE` пишет GPS-трек, но
  это не turn-by-turn навигация.
- [ ] **Свой tile-сервер / офлайн-карты (`C-12`, `P2-10`).** Сейчас публичные
  `tile.openstreetmap.org` + зеркало `tile.openstreetmap.de`. По OSM Tile Usage Policy
  нужен валидный `User-Agent` и умеренная нагрузка; для массового использования нужен
  свой tile-сервер или офлайн-тайлы. Без интернета карта не работает (подложка без
  тайлов, маршруты/поиск/POI — ошибка с «Повторить»).
- [ ] **Маршруты без OSRM.** Если оба сервера недоступны, показывается честная схема по
  прямой (`onRoads: false`, оценка 42 км/ч), а не дорожный маршрут; кнопка «Повторить по
  дорогам OSRM» помогает повторить запрос.
- [ ] **Публичные сервисы нестабильны.** Overpass: `overpass-api.de` бывало 502,
  `maps.mail.ru` — таймаут, работает `overpass.openstreetmap.fr`; OSRM-зеркало иногда
  отвечает дольше 8 с. Это внешние ограничения, не баги приложения.
- [ ] **Точность последней известной позиции.** `locate()` может вернуть последнюю
  известную точку возрастом до 30 минут с флагом `stale: true`; в UI это не выделяется
  отдельным предупреждением (надо учитывать, если пользователь пожалуется на «старую»
  позицию).
- [ ] **Фоновая геолокация.** Нет background location / foreground service; разрешения
  `ACCESS_COARSE_LOCATION` и `ACCESS_FINE_LOCATION` есть в манифесте, но поведение на
  конкретных OEM-прошивках (энергосбережение) не проверялось.
- [ ] **`RideModeScreen`** всё ещё создаёт `const LocationService()` напрямую, а не через
  `locationServiceProvider`. Тесты проходят; при доработке навигации/тестов RIDE лучше
  перевести на провайдер (технический долг, не блокер).

### Этапы продукта (ещё не начаты)

- [ ] **«Навигация по меню»** (`N-1…N-6`): пройти все 10 вкладок и 38 маршрутов, единая
  логика кнопки «Назад» Android, карта путей, связки с картой, доступность (360×640,
  SafeArea, зоны ≥44 dp), автотесты навигации. **Это следующий этап после проверки карты.**
- [ ] **«Общение и мессенджер»** (`M-1…M-5`): чаты только локально; нет Supabase Realtime,
  offline-очереди, push, реальных голосовых комнат LiveKit, живой модерации.
- [ ] **«Лента новостей»** (`F-1…F-4`): лента локальная; нет реальных фото/медиа Storage,
  полноценной пагинации/синхронизации/офлайн-режима.
- [ ] **«Уведомления»** (`U-1…U-4`): уведомления локальные; нет FCM/APNs, deep link,
  тихих часов и серверной доставки.

### Сервер, релиз, платформы

- [ ] **Supabase не подключён:** проект не создан, миграции `supabase/migrations/0001_init.sql`,
  `0002_admin.sql` и edge-функция `trip-assistant` — только черновики; ключей нет; RLS на
  живом проекте не проверялся.
- [ ] **LiveKit, push, облачный ИИ** не подключены (нужны проект и ключи).
- [ ] **Веб-админка `admin/`** — статическая панель, проверенная только на mock-Supabase
  (mock-E2E 21 проверка), не на живом проекте.
- [ ] **Нет remote и CI-прогона:** `.github/workflows/android.yml` и `ios.yml` — черновики,
  на GitHub не запускались. `.gitignore` исключает `android/gradlew`, `android/gradlew.bat`,
  `gradle-wrapper.jar` — потенциальная проблема CI (`P1-10`, проверить при `P1-7`).
- [ ] **Подпись:** release APK подписан **отладочным ключом** (`signingConfig = debug`).
  Для Google Play/RuStore нужен свой keystore (`P1-8`), ключи в git не коммитить.
- [ ] **iOS:** IPA не собран; нужна macOS + Xcode + сертификат Apple Developer (`P1-9`).
- [ ] **Камера/галерея** не подключены — используются встроенные векторные метки-обложки.
- [ ] **`C-10` и далее:** `0.1.0+5` пользователь подтвердил на телефоне как стабильный;
  `0.1.0+6` — ещё нет.

---

## 4. Правила, которые нельзя нарушать

1. **Пользователь не программист.** Правим файлы напрямую, без просьб «напишите код»;
   общение и отчёты — на русском, простыми словами, честно о проверках и ограничениях.
2. **Не удалять чужие файлы** вне репозитория и **не выполнять платные операции** без
   согласия владельца.
3. **Идентификаторы и БД:** `applicationId`, `namespace`, `AppConfig.appId` =
   `app.rideon.mobile`, БД `rideon.db` — не менять без подтверждения.
4. **Названия TWIND** (см. список в разделе 1) сохранять.
5. **Локализация:** русский по умолчанию; все строки через `tr(...)` (не «сырой» текст),
   новые строки сразу в `lib/core/l10n/en_strings.dart`; после изменений —
   `python tools/check_l10n.py` → `missing 0`. Переключение языка — без перезапуска.
6. **Дизайн:** только токены из `lib/core/theme/`, плоские поверхности, векторные иконки,
   без эмодзи.
7. **Приватность и безопасность:** геолокация по умолчанию приватна, координаты не
   публикуются без явного согласия; дом маскируется; никаких наград за скорость; фото-квесты
   только после полной остановки; TWIND — не экстренная служба.
8. **Без демо-контента и имитации.** Нет выдуманных райдеров/постов/клубов/поездок; если
   сервис не подключён — UI говорит «не подключено», а не изображает работу.
9. **После значимых изменений:** `flutter analyze`, `flutter test`, при необходимости
   `flutter build apk --release`; результаты — в `ROADMAP.md` (пульс + журнал),
   `CHECKLIST.md`, `docs/PROGRESS.md`; новые тесты на исправления.
10. **Git:** локальный `main`; осмысленные коммиты; бинарники `releases/*.apk`,
    `releases/*.exe` не коммитятся (`.gitignore`), `.sha256` и README — коммитятся; релизы
    помечаются тегом `v0.1.0+N`. В конце значимой сессии — коммит и обновление памяти.

---

## 5. Технические нюансы и грабли

### Карта (`RideMap`, `MapScreen`)

- **CARTO не использовать.** `basemaps.cartocdn.com` отдаёт HTTP 200 с заглушкой
  «API KEY REQUIRED» (~2 КБ). Только `kOsmTileUrl` + `fallbackUrl` `kOsmFallbackTileUrl`.
- **`TileLayer` мутирует `headers`** (`putIfAbsent('User-Agent', …)`): передавать
  `NetworkTileProvider(headers: <String, String>{...})` — обычную изменяемую map, не
  `const`, иначе `UnsupportedError: Cannot modify unmodifiable map`.
- **Тёмный стиль** — `ColorFiltered(colorFilter: kDarkMapFilter, child: TileLayer(...))`,
  не на всю карту, иначе фильтруются маркеры/линии.
- **Атрибуция OSM обязательна.** В `MapScreen` — `attributionInsets: EdgeInsets.only(bottom: 172)`,
  чтобы её не закрывали нижние панели.
- **Камера:** `focus` + `focusNonce` (увеличивать nonce, чтобы повторить центрирование на
  ту же точку), `focusZoom` (клампится в `minZoom..maxZoom`), `fitAll` + `bounds` +
  `fitPadding`. `initialZoom` при `fitAll` — 11.2. Не вызывать `_applyView()` на каждое
  изменение `userPos` — только при смене bounds/fitAll/focus/focusNonce или первом
  появлении `userPos`. `_applyView()` имеет retry (до 6 раз), т.к. карта может быть ещё не
  готова.
- **Маркеры:** `width`/`height = 64` и `Align(alignment: Alignment(-anchor.x, -anchor.y))` —
  не менять без проверки, иначе маркеры съезжают.
- **Синяя точка:** `MapScreen` передаёт `userPos: _hasFix ? state.me.pos : null`;
  `RouteCreateScreen` — `userPos: _meLocated ? state.me.pos : null`. `state.me.pos` по
  умолчанию `kCityCenter` (Москва) — **никогда не рисовать точку по умолчанию**.
- **Фикс и POI:** после `locate()` успешный результат сохраняется `setMyPosition`, после
  чего POI перезагружаются `placesProvider.load(pos, force: true)`.
- **Настройки:** `MapScreen` — `WidgetsBindingObserver`; на `AppLifecycleState.resumed`
  повторяет `_locate(silent: true)`. Кнопка «Настройки» выбирает
  `openLocationSettings()` при `serviceDisabled` и `openAppSettings()` при отказе в
  разрешении.
- **Планировщик маршрута:** тап по карте даёт `GeoPoint` через `onTapGeo`; без фикса
  первый тап — старт, второй — финиш; с фиксом и «Старт от меня» первый тап — финиш.
  Точки ближе 0.03 км отклоняются. Запросы OSRM защищены `_routeRequestId` от гонок.
  `GeoBounds.fromPoints` + `fitAll` вписывают маршрут. «Сохранить» вызывает
  `createRoute` (+20 XP, `photoAsset`, `title` до 48 символов); «В RIDE» —
  `setActiveRoute` и `context.go('/ride')`; `RideModeScreen` показывает активный маршрут.
- **Поиск:** Nominatim (`places`/`geocoding`), результат в `_MapSearchSheet` становится
  финишем; учитывать `User-Agent` и ограничения публичного Nominatim.
- **OSM Tile Usage Policy:** предупреждение `flutter_map` о публичных тайлах в логах —
  ожидаемо. Не запускать массовые загрузки тайлов; при развитии — свой сервер/офлайн
  (`C-12`, `P2-10`).

### Геолокация и маршрутизация

- `LocationService.locate()` — единый вход для UI; `currentPosition()` — совместимая
  обёртка (`locate().pos`), `positionStream()` — поток `GpsFix` для RIDE/помощи.
- В `flutter test` GPS-плагин бросает `MissingPluginException`; `locate()` обязан вернуть
  `LocationResult.failed(LocationFailure.unavailable)`, а не упасть. HTTP-запросы в тестах
  получают 400 — `RoutingService.route()` возвращает `null`, экран показывает fallback.
- `RoutingService`: координаты в OSRM — `lng,lat;lng,lat` (сначала долгота!); ответ
  `code == 'ok'`, `routes[0].distance` (метры), `duration` (секунды),
  `geometry.coordinates` (пары `[lng, lat]`); прореживание до 24 точек; кэш по строке
  координат. Таймаут 8 с на сервер, серверы перебираются по очереди.
- `RouteResult.estimate` — не «настоящий» маршрут: `onRoads: false`, 42 км/ч; UI обязан
  показывать бейдж «По прямой» и кнопку повтора.
- Фоновая геолокация/`positionStream` в `TWIND RIDE` существует, но ведение по маршруту
  на карте (`C-13`) не реализовано.

### Тесты

- Вьюпорт `widget_test.dart`: телефон 430×932 (physical 1290×2796, DPR 3.0); шрифт Ahem
  (символы — квадраты), поэтому не полагаться на ширину текста в пикселях.
- `setUp(() => setL10nLanguage('ru'))`; смена языка пересоздаёт `KeyedSubtree`
  (`ValueKey('l10n-$lang')`), снекбары при этом сбрасываются — не проверять их после
  переключения языка.
- `pumpTwind` принимает `overrides`; `Override` импортируется из
  `package:flutter_riverpod/misc.dart`. Для карты есть `FakeLocationService` и
  `FakeRoutingService`; новые тесты карты используют их, а не реальные сеть/плагин.
- Тап по карте в тесте: `Offset(215, 470)` попадает в `FlutterMap` и не перекрыт
  оверлеями.
- Клавиатура: `tester.view.viewInsets = FakeViewPadding(bottom: 900)` и
  `resetViewInsets()` в конце; `onboardedState()` задаёт email/пароль/имя/никнейм, т.к.
  `EditProfileScreen._save` требует имя ≥2 и никнейм ≥3.
- `testWidgets`/`test` итого 70: 18 logic + 32 controller + 5 map_services + 15 widget.
  Если добавили тест — обновите число в `ROADMAP.md`, `CHECKLIST.md`, `docs/PROGRESS.md`,
  `docs/RELEASE_NOTES.md`, `README.md`, `docs/ARCHITECTURE.md`, `HANDOFF.md` (если
  успеваете; главное — не оставлять ложных чисел).
- `tools/check_l10n.py` ищет только литералы `tr('...')` (одинарные кавычки); динамические
  или двойные кавычки/конкатенацию он не видит — добавляйте строки в словарь вручную и
  проверяйте тестами. Старый временный `$env:TEMP\opencode\twind_tools\missing.py` больше
  не нужен; актуальный скрипт — в репозитории.

### Среда Windows / PowerShell

- Проект: `C:\Users\Lexon\OneDrive\Desktop\RIDEON` (OneDrive-папка, git). PowerShell 5
  ru-RU: для UTF-8 вывода — `[Console]::OutputEncoding=[System.Text.Encoding]::UTF8`,
  для Python — `$env:PYTHONIOENCODING="utf-8"`. Перенаправление `>` может создать
  UTF-16LE лог.
- Переменные окружения в каждом новом shell:
  ```powershell
  $env:Path="C:\dev\sdk\flutter\bin;C:\dev\tools\jdk17\jdk-17.0.21.1+2\bin;$env:Path"
  $env:JAVA_HOME="C:\dev\tools\jdk17\jdk-17.0.21.1+2"
  $env:ANDROID_HOME="C:\dev\sdk\android"
  ```
- `flutter analyze` / `flutter test` запускать **только из корня проекта** (в
  `C:\Users\Lexon\.config\opencode` нет `pubspec.yaml`).
- **OneDrive + Gradle:** `flutter build apk --release` может упасть с
  `java.nio.file.AccessDeniedException` на `mergeReleaseNativeLibs` / удалении
  `build\app`. Лечение:
  ```powershell
  & .\android\gradlew.bat --stop
  if (Test-Path build\app) { Remove-Item build\app -Recurse -Force }
  flutter build apk --release
  ```
- **`flutter test` «failed to delete build\unit_test_assets»:** удалить
  `build\unit_test_assets` (и при необходимости остановить висящие `dart`/`java`), затем
  повторить `flutter test`.
- **Inno Setup:** `ISCC.exe` — `C:\dev\tools\innosetup\ISCC.exe`. При
  `EndUpdateResource failed (110)` удалить `installer\build` и повторить; скрипт
  `tools\build_installer.ps1` сам пересоздаёт `installer\build`. Установщик встраивает
  `releases\README.md`, `twind.apk`, `TwindPhoneInstall.exe` и adb.
- **Порядок релиза:** сначала обновить `README.md`, `installer/README.md`,
  `releases/README.md` (и `.sha256`/хеши в доках), **потом** собирать установщик. Если
  `releases/README.md` изменился после сборки — установщик нужно пересобрать и обновить
  его размер/хеш в доках.
- **`aapt2`:** `C:\dev\sdk\android\build-tools\36.0.0\aapt2.exe dump badging <apk>`.
  Проверять `package name='app.rideon.mobile'`, `versionCode`, `versionName`,
  `application-label:'TWIND'`, `launchable-activity: app.rideon.mobile.MainActivity`.
  Класс `MainActivity` в `classes.dex` можно проверить Python-поиском строки
  `Lapp/rideon/mobile/MainActivity;` в распакованном `classes.dex`.
- **Тихая проверка установщика:** запуск с `/VERYSILENT /SUPPRESSMSGBOXES /NORESTART
  /DIR="<temp>" /TASKS=`, сверить SHA-256 установленного `twind.apk` с релизным APK,
  проверить `README.md` внутри, затем `/VERYSILENT` у `unins000.exe` и убедиться, что
  каталог удалён.

---

## 6. Команды (шпаргалка)

```powershell
# Окружение
$env:Path="C:\dev\sdk\flutter\bin;C:\dev\tools\jdk17\jdk-17.0.21.1+2\bin;$env:Path"
$env:JAVA_HOME="C:\dev\tools\jdk17\jdk-17.0.21.1+2"
$env:ANDROID_HOME="C:\dev\sdk\android"

# Проверки (из корня проекта)
flutter analyze
flutter test
$env:PYTHONIOENCODING="utf-8"; python tools\check_l10n.py   # keys 1173 literals 1151 missing 0

# Release APK
& .\android\gradlew.bat --stop
if (Test-Path build\app) { Remove-Item build\app -Recurse -Force }
flutter build apk --release   # build\app\outputs\flutter-apk\app-release.apk
# скопировать в releases\twind-v0.1.0+6-release.apk, пересчитать .sha256 (ascii: "<hash>  <name>")

# Установщик Windows
$env:ANDROID_HOME="C:\dev\sdk\android"
powershell -NoProfile -ExecutionPolicy Bypass -File tools\build_installer.ps1
# → releases\TWIND-Setup-0.1.0+6.exe + .sha256
```

Версия `0.1.0+N` живёт в: `pubspec.yaml`, `lib/core/config/app_config.dart`,
`installer/rideon.iss`, `installer/RideOnPhoneInstall.cs`, `tools/build_installer.ps1`.

---

## 7. Git и релизы сейчас

- Ветка `main`, последний коммит релиза — `639e4f5` (`fix(map): real OSM tiles,
  auto-location, on-map route planner; release 0.1.0+6`), тег `v0.1.0+6`.
  Предыдущий релиз — `0adfd92`, тег `v0.1.0+5`.
- После `639e4f5` будет отдельный коммит с этим `HANDOFF.md`, `tools/check_l10n.py` и
  правками документов (см. `git log -1`).
- Remote не создан. Бинарники в git не входят; в `releases/` лежат только файлы `+6`
  (`twind-v0.1.0+6-release.apk`, `TWIND-Setup-0.1.0+6.exe`, их `.sha256`, `README.md`).
  Файлы `+5` удалены из `releases/` (их хеши остались в истории документов).
- APK `+7`: 65 184 999 байт, SHA-256 `9c09e2019032300f29214ef1e07135f35b5e2faef861471629794e2683616e43`.
- Установщик `+7`: 27 966 268 байт, SHA-256 `bc3dc0b2e989f33dc774a8cf9eb658c675a23a5a50647425c6b649514d99d97b`.
- Релиз подписан отладочным ключом; для публикации нужен свой keystore.

---

## 8. Следующие шаги по приоритету

1. **Дождаться проверки пользователя `C-10`** на телефоне в `0.1.0+6`:
   - видны ли тайлы карты и тёмный стиль;
   - запрашивается ли разрешение геолокации, появляется ли синяя точка;
   - строится ли маршрут по дорогам, работают ли «Сохранить» и «В RIDE».
   При проблеме — сначала воспроизвести по коду/тестам, исправить, поднять версию `+7`
   (или патч-релиз по правилам), пересобрать APK/установщик и попросить проверить снова.
2. **Этап «Навигация по меню»** (`N-1…N-6` в `CHECKLIST.md`): пройти все 10 вкладок и
   38 маршрутов, единая логика «Назад», карта путей, связки с картой, доступность
   (360×640, SafeArea, ≥44 dp), автотесты навигации. Это следующий приоритет продукта.
3. **«Общение и мессенджер»** (`M-1…M-5`), **«Лента новостей»** (`F-1…F-4`),
   **«Уведомления»** (`U-1…U-4`) — сначала локальная часть, затем серверная, когда будут
   доступы/ключи.
4. **Карта дальше:** `C-11` (пересечение райдеров: согласие + TTL + `nearby_riders`),
   `C-12` (свой tile-сервер/офлайн-тайлы), `C-13` (ведение по маршруту).
5. **Параллельно, когда появятся доступы:** `P1-6` remote, `P1-7` CI, `P1-8` keystore,
   `P1-9` iOS, `P1-10` gradlew/wrapper в git; `P2-1…P2-10` Supabase/LiveKit/push/ИИ.
6. **В конце каждой сессии:** обновить «Пульс» и «Журнал сессий» в `ROADMAP.md`,
   галочки в `CHECKLIST.md`, при необходимости `docs/PROGRESS.md`, и сделать коммит.

---

## 9. Карта документов

- [`AGENTS.md`](AGENTS.md) — обязательные правила для ИИ и разработчиков.
- [`HANDOFF.md`](HANDOFF.md) — этот файл: эстафета, нюансы, что не сделано.
- [`HANDOFF_PROMPT.md`](HANDOFF_PROMPT.md) — готовый промт для вставки в новую сессию ИИ.
- [`ROADMAP.md`](ROADMAP.md) — «Пульс», паспорт, среда/команды, релизы, журнал сессий, риски.
- [`CHECKLIST.md`](CHECKLIST.md) — операционные задачи `C-*`, `N-*`, `M-*`, `F-*`, `U-*`,
  `P0-*`, `P1-*`, `P2-*`, `P3-*`, `R-*` и галочки.
- [`docs/PROGRESS.md`](docs/PROGRESS.md) — подробный дневник изменений и проверок.
- [`docs/RELEASE_NOTES.md`](docs/RELEASE_NOTES.md) — заметки к `0.1.0+6` и история `+5`.
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — архитектура, данные, серверный черновик.
- [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md) — цвета, шрифты, компоненты.
- [`README.md`](README.md) — пользовательское описание, установка, структура.
- [`releases/README.md`](releases/README.md) — артефакты, хеши, установка (встраивается в установщик).
- [`installer/README.md`](installer/README.md) — как работает и собирается Windows-установщик.
- [`admin/README.md`](admin/README.md), [`supabase/README.md`](supabase/README.md) — админка
  и серверный черновик.
- [`TODO.md`](TODO.md) — исторический чек-лист по релизам.

## 10. Быстрый критерий готовности для следующего ИИ

- Понял, что `0.1.0+6` — это **проверенная статически/тестами, но ещё не на телефоне**
  версия с рабочей картой; не выдаёт её за проверенную на устройстве.
- Знает, что `CARTO` — заглушка, а OSM-тайлы требуют `User-Agent` и умеренной нагрузки.
- Не рисует синюю точку на Москве по умолчанию и не ставит «Старт от меня» от выдуманной
  позиции.
- После правок запускает `flutter analyze`, `flutter test`, `python tools/check_l10n.py`,
  добавляет тесты и обновляет память проекта.
- Не трогает `app.rideon.mobile`, `rideon.db`, названия TWIND и бинарники в git без
  необходимости/подтверждения.
