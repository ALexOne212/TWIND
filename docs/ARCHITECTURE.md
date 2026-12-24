# TWIND — Архитектура

> Версия 0.1.0+6. Документ описывает то, что реально реализовано в коде, и отдельно —
> серверный черновик, который ещё не подключён. Актуальное состояние, ограничения и
> следующие шаги для передачи — в [`HANDOFF.md`](../HANDOFF.md).

## 1. Общая схема

```
┌──────────────────────── Flutter-приложение (Android / iOS) ────────────────────────┐
│                                                                                     │
│  main.dart                                                                          │
│    ├─ SqliteStorage.open()  (sqflite, rideon.db, таблица docs)                       │
│    │     └─ при ошибке → MemoryStorage (резервный режим)                             │
│    ├─ AppRepository.load()  (buildInitialState() при первом запуске, без демо-данных)│
│    └─ ProviderScope(overrides: appControllerProvider ← AppController(repo, initial)) │
│                                                                                     │
│  RideOnApp (MaterialApp.router, тема, DarkStatusBar)                                 │
│    └─ GoRouter (app_router.dart)                                                     │
│         ├─ /onboarding, /auth/login, /auth/register                                  │
│         └─ ShellRoute (10 вкладок; на телефоне док 5×2, на ширине ≥840 — рейл)        │
│              /feed /map /ride /quests /voice /garage /who-rides /clubs /music /profile│
│              + 28 вторичных маршрутов вне shell (всего 38 path-записей)               │
│              плавное переключение — _AnimatedContent (fade + сдвиг)                   │
│                                                                                     │
│  AppController extends Notifier<AppState>                                            │
│    ├─ мутирует AppState in-place и вызывает state = state.next()                     │
│    ├─ каждая мутация пишет изменённый документ через AppRepository.saveDoc/deleteDoc │
│    ├─ очередь записей: Future-цепочка в AppRepository (_enqueue)                     │
│    └─ XP, уровни, достижения, квесты, уведомления — здесь                           │
└─────────────────────────────────────────────────────────────────────────────────────┘
        │ HTTPS с устройства (без API-ключей)            │ этап 2, не подключено
        ▼                                               ▼
┌──────────────────────────────────────┐   ┌──────────────────────────────────────────┐
│ Открытые сервисы OpenStreetMap       │   │ Supabase (черновик) / LiveKit / push / ИИ│
│ • тайлы OSM (flutter_map, +зеркало)  │   │ PostgreSQL + PostGIS + RLS, Auth, Storage│
│ • Overpass API — места (PlacesService)│  │ Edge Function trip-assistant (Deno)      │
│ • Nominatim — поиск (GeocodingService)│  │ статус в UI: «не подключено»             │
│ • OSRM — маршруты (RoutingService)   │   └──────────────────────────────────────────┘
└──────────────────────────────────────┘
```

## 2. Слои

| Слой | Файлы | Ответственность |
| --- | --- | --- |
| Точка входа | `lib/main.dart` | Инициализация БД, загрузка состояния, переопределение провайдера. Никаких сетевых вызовов. |
| Приложение | `lib/app.dart` | `MaterialApp.router`, тема, `DarkStatusBar`, роутер. |
| Конфиг | `lib/core/config/app_config.dart` | Только `String.fromEnvironment`; секретов в коде нет. |
| Локализация | `lib/core/l10n/l10n.dart`, `en_strings.dart` | `tr('русская строка', [args])` + словарь `en` (1148 записей), `setL10nLanguage`, `isEnglish`; `context.t` оставлен как совместимая обёртка. |
| Тема | `lib/core/theme/app_theme.dart` | Токены цветов, градиенты, `AppText`, `buildAppTheme()`. |
| Роутер | `lib/core/router/app_router.dart` | `routerProvider`, `redirect` по `settings.onboarded`; `ShellRoute` с 10 вкладками и вторичные маршруты вне shell. |
| Сервисы | `lib/core/services/*.dart` | Геолокация (`geolocator`), правила приватности, `PlacesService` (Overpass), `RoutingService` (OSRM), `GeocodingService` (Nominatim), генератор маршрутов, планировщик поездок, музыка. |
| Утилиты | `lib/core/utils/*.dart` | Геометрия (`haversineKm`, `buildLoop`), форматирование (`formatKm`, `photoAsset`, `timeAgo`), геймификация (`Xp`, `levelForXp`, `levelInfo`). |
| Данные | `lib/data/models.dart`, `defaults.dart`, `storage.dart`, `repository.dart` | Модели с `toJson/fromJson`, чистое стартовое состояние `buildInitialState()`, SQLite-хранилище, репозиторий. |
| Состояние | `lib/state/app_controller.dart`, `places_controller.dart` | Вся бизнес-логика: локальный auth, лента, поездки, квесты, гараж, приватность, чаты, клубы, помощь, встречи, жалобы, уведомления; `placesProvider` загружает POI и публикует их в `AppState.places`. |
| UI-кит | `lib/widgets/common.dart`, `kit.dart`, `post_card.dart`, `ride_map.dart`, `icons.dart` | Кнопки, карточки, шторки, поля, аватары, бейджи, векторные `CoverImage`/`AppLogo`, карта `flutter_map`, компактная карточка поста. |
| Оболочка | `lib/features/shell/app_shell.dart` | `_ShellTab` (10 вкладок), `_AnimatedContent` (плавный переход), `_BottomDock` (5×2 на телефоне), `_SideRail` (ширина ≥ 840). |
| Экраны | `lib/features/<домен>/*.dart` | Основные экраны — `TWIND HOME/MAPS/RIDE/QUEST/VOICE/GARAGE/CREW/CLUBS/WAVE/PROFILE`; всего 38 маршрутов. |

## 3. Хранение данных

### 3.1 Локальная SQLite (работает)

`SqliteStorage` (`lib/data/storage.dart`) создаёт БД `rideon.db` с таблицей:

```sql
CREATE TABLE docs (
  collection TEXT NOT NULL,
  id TEXT NOT NULL,
  data TEXT NOT NULL,          -- JSON документа
  updated_at INTEGER NOT NULL, -- ms since epoch
  PRIMARY KEY (collection, id)
);
```

Это документное хранилище: каждая коллекция соответствует будущей таблице Supabase.

| Коллекция | Модель | Примечание |
| --- | --- | --- |
| `settings` (id `app`) | `Settings` | onboarded, currentUserId, accountEmail/passwordHash/passwordSalt, приватность, дом (`home`), радиус, язык. |
| `riders` | `Rider` | Владелец устройства `me` и добавленные им райдеры; демо-райдеров нет. |
| `posts`, `comments` | `Post`, `Comment` | Комментарии также вложены в `Post.comments`. |
| `routes` | `RoutePlan` | Точки маршрута — список `GeoPoint`, дорожная геометрия и данные OSRM. |
| `places` | `Place` | Пользовательские места и реальные POI OpenStreetMap (`osm_*`, `rating = 0`). |
| `trips` | `Trip` | Только реальные GPS-заезды; `isDemo` удалён. |
| `clubs`, `chats`, `rooms` | `Club`, `Chat` (с `messages`), `VoiceRoom` | |
| `quests`, `achievements` | `Quest`, `Achievement` | Прогресс и разблокировка хранятся в самих документах. |
| `bikes`, `maintenance` | `Bike`, `MaintenanceItem` | |
| `help_requests`, `meets` | `HelpRequest`, `Meet` | |
| `notifications`, `reports` | `AppNotification`, `Report` | Локальный центр уведомлений; жалобы `local_pending`. |

`AppRepository`:
- `load()` — ждёт завершения очереди записей, читает все документы; если настроек нет —
  создаёт и сохраняет `buildInitialState()`; если среди райдеров нет `me` — откатывается
  на `buildInitialState()`.
- `persistAll(state)` — очищает и перезаписывает всё (используется при первом запуске и
  `resetUserData()`).
- `saveDoc(collection, id, data)` / `deleteDoc(...)` — точечная запись, сериализована
  через `_queue` (ошибки записи не роняют приложение).
- `reset()` — очищает хранилище.

`main.dart` при любой ошибке открытия/чтения БД переходит на `MemoryStorage` — приложение
всё равно запускается.

### 3.2 Состояние и реактивность

- `appControllerProvider = NotifierProvider<AppController, AppState>`.
- `AppState.next()` возвращает новый корневой объект с `rev + 1`, разделяя те же списки
  сущностей (мутации выполняются in-place, затем `state = state.next()`).
- Селекторы состояния — методы/геттеры `AppState` и `AppController` (`postById`,
  `routeById`, `unreadNotifications`, `level`, `nearby` и т. д.).
- Экраны — `ConsumerWidget` / `ConsumerStatefulWidget`; читают `ref.watch(appControllerProvider)`
  и вызывают методы `ref.read(appControllerProvider.notifier)`.

### 3.3 Сессия и режимы

| Ситуация | Как включается | `settings` |
| --- | --- | --- |
| Первый запуск | нет документа `settings/app` | `buildInitialState()`: `onboarded=false, currentUserId=null, hasAccount=false` |
| Локальная регистрация | `register(name, username, email, password)` | `onboarded=true, currentUserId=me.id, hasAccount=true`, пароль — хеш + соль |
| Локальный вход | `login(emailOrUsername, password)` | `onboarded=true, currentUserId=me.id` |
| Выход | `logout()` | `onboarded=false, currentUserId=null`, контент сохраняется |
| Сброс данных | `resetUserData()` | контент очищается, аккаунт/язык/приватность/дом сохраняются |

Демо-режима нет: онбординг предлагает только «Создать аккаунт» или «Войти». Локальные
вход и регистрация — **не** Supabase Auth: они меняют сессию на устройстве и сразу
открывают приложение. Для реальных аккаунтов нужен этап 2.

## 4. Геймификация и квесты

- XP-константы (`lib/core/utils/gamification.dart`):
  `post 15, comment 3, routeCreate 20, meetJoin 10, meetCreate 15, tripReal 20,
  bikeAdd 10, maintenanceDone 5, clubJoin 5, helpCreate 10, helpRespond 25, chatMessage 1`.
- Уровни: 1-й — до 250 XP, затем порог каждого следующего уровня растёт на 100 XP
  (350, 450, 550, …). `levelForXp(1250) == 4`.
- Повторные награды ограничены: `_helpXpAwarded` (отклик на помощь — один раз на запрос),
  `_maintenanceXpAwarded` (пункт обслуживания — один раз на пункт), вступление в клуб —
  только при переходе `joined false → true`, поездка — только новая запись.
- Скорость нигде не участвует в начислении XP. В `Trip` есть `avgSpeedKmh`/`maxSpeedKmh`
  только как справочная информация.
- Квесты: ежедневные и командные считают прогресс из реальных действий
  (км, посты, комментарии, маршруты, обслуживание и т. п.). Фото-квесты
  (`completePhotoQuest`) проверяют по порядку: квест существует и он фото → не выполнен
  ранее → остановка подтверждена → позиция в радиусе квеста. Завершение даёт XP квеста и
  бонус, достижения пересчитываются (`_recomputeAchievements`).
- Фото-квесты работают на реальных данных: точка устройства и геозона квеста; без
  подтверждения остановки или вне геозоны квест не засчитывается. Временного демо-режима
  больше нет.

## 5. Приватность и геолокация

- `Settings`: `showOnMap=false`, `shareWithFriends=false`, `nearbyEnabled=true`,
  `pushEnabled=true`, `hideHomeRadiusM=1000` (допустимо 500–5000), `language='ru'`.
- `setShowOnMap(true)` — явное согласие; включает и `nearbyEnabled`.
- Дом: `setHome(pos)` / `clearHome()`. В UI показывается только `maskedHome()`
  (например, `55.8••, 37.6••`) или «не задана».
- `privacy.dart`:
  - `isHiddenByHome(settings, pos)` — точка внутри радиуса скрытия дома.
  - `nearbyRiders(state)` — пустой список, если `!nearbyEnabled`; исключает `me` и
    райдеров, скрытых своим домом; сортирует по расстоянию от `me.pos`.
  - `coarseArea(pos)` — грубая область (одна цифра после запятой).
- Реальный GPS — `LocationService.currentPosition()` (geolocator, разрешения запрашиваются
  на месте). Если сервис недоступен или разрешение не выдано, RIDE MODE и фото-квесты
  показывают честное сообщение; демо-заездов и демо-точек нет.

## 6. TWIND RIDE

- `RideModeScreen` ведёт запись через поток позиций `geolocator` и считает
  дистанцию/время/среднюю скорость. Демо-симуляции больше нет.
- По завершении вызывается `addTrip(...)`; `AppController` начисляет +20 XP, создаёт
  уведомление «Поездка записана» и обновляет прогресс дневного квеста по км.
- В UI явно указано, что приложение не является средством безопасности и не заменяет
  экстренные службы.

## 7. Карта, места, поиск и маршруты

- `RideMap` (`lib/widgets/ride_map.dart`) — `flutter_map` 8.4 + `latlong2`: тайлы
  OpenStreetMap без ключей (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`, резерв
  `fallbackUrl` `https://tile.openstreetmap.de/{z}/{x}/{y}.png`; CARTO-тайлы не
  используются — отдают заглушку «API KEY REQUIRED»), тёмный `ColorFiltered`
  (`kDarkMapFilter`) только вокруг `TileLayer`, `MarkerLayer` (маркеры `RideMarker` с
  `MapPin`/иконками), `PolylineLayer` (`RidePolyline`), `MapController`, `onTapGeo`,
  синяя точка `userPos`, явные `focus` / `focusNonce` / `focusZoom`, `fitAll` по
  `bounds`, `attributionInsets`, атрибуция «© OpenStreetMap contributors»,
  `User-Agent: TWIND/0.1.0 (app.rideon.mobile)`. `NetworkTileProvider.headers` —
  изменяемая map (её дополняет `TileLayer`). API (`RideMap`, `RideMarker`,
  `RidePolyline`, `GeoBounds`, `MapPin`) сохранён для всех экранов.
- **Геолокация (`LocationService`, `locationServiceProvider`):** `locate()` проверяет
  GPS, запрашивает разрешение, пробует high → medium → свежую последнюю известную
  позицию (≤30 мин) и возвращает `LocationResult` (`pos` / `failure`: `serviceDisabled`,
  `permissionDenied`, `permissionDeniedForever`, `timeout`, `unavailable`, `stale`).
  `currentPosition()` и `positionStream()` — совместимые обёртки для `TWIND RIDE` и
  помощи; без GPS-плагина сервис мягко возвращает `unavailable`, не бросая исключение.
- `MapScreen`: при открытии сама вызывает `_locate(silent: true)` и центрирует карту
  на райдере (зум 15.5); при ошибке — карточка с причиной и кнопками «Настройки» /
  «Повторить», повтор при возврате из настроек; слои райдеров (по согласию), реальных
  мест, маршрутов, встреч; поиск Nominatim с пином; планировщик маршрута на карте:
  «Маршрут» → «Старт от меня» / тап (без GPS первый тап — старт, второй — финиш) /
  место из поиска → OSRM → полилиния, км/мин, бейдж «По дорогам OSRM» / «По прямой»,
  «Повторить по дорогам OSRM», «Сохранить» (`createRoute`), «В RIDE» (`setActiveRoute`
  → `/ride`), сброс; «Рядом со мной» — только локальный список по правилам приватности.
- **Места (`PlacesService`, `PlacesController`):** Overpass API, 3 зеркала по порядку
  (`overpass.openstreetmap.fr`, `overpass-api.de`, `maps.mail.ru`), 8 категорий
  (`cafe`, `fuel`, `wash`, `view`, `photo`, `nature`, `road`, `service`), радиус 3–4,5 км,
  до 16 мест на категорию, кэш 10 минут, дедупликация параллельных запросов, таймаут
  14 с на зеркало; при недоступности всех зеркал — устаревший кэш или `PlacesException`.
  `rating = 0` означает «нет рейтинга» — рейтинги и отзывы не выдумываются.
  `PlacesController` (`placesProvider`) публикует выдачу в `AppState.places` через
  `AppController.setNearbyPlaces` (заменяет `osm_*`, сохраняет пользовательские места).
- **Поиск (`GeocodingService`):** Nominatim `/search` (`format=jsonv2`, `limit=6`,
  `accept-language` ru/en, `viewbox` ±1,5° вокруг позиции, таймаут 15 с); ошибки сети
  возвращают пустой список.
- **Маршруты (`RoutingService`, `routingServiceProvider`):** OSRM
  `router.project-osrm.org/route/v1/driving/…` и резерв
  `routing.openstreetmap.de/routed-car/route/v1/driving/…`
  (`overview=full&geometries=geojson&steps=false`), до 24 точек (прореживание), кэш,
  таймаут 8 с на сервер, битые ответы отбраковываются; при недоступности обоих —
  `RouteResult.estimate` по прямой (42 км/ч) с флагом `onRoads = false`. Используется
  на карте, в конструкторе маршрута, «Удиви меня» и помощнике поездок. Конструктор
  маршрута при открытии определяет реальную позицию, «Старт от меня» ставит её без
  сдвига, карта вписывает точки/трек.
- `mapLibreStyleUrl` остаётся опциональной настройкой на будущее (`AppConfig.mapLibreStyleUrl`).

## 7.1 Локализация

- `tr(String ru, [List<Object?>? args])` возвращает русскую строку или перевод из
  `enStrings` (`lib/core/l10n/en_strings.dart`), подставляя `{0}`, `{1}`, …; `isEnglish`
  зависит от `setL10nLanguage(lang)`.
- `RideOnApp.build` вызывает `setL10nLanguage(settings.language)` и оборачивает роутер в
  `KeyedSubtree(key: ValueKey('l10n-$lang'))`, поэтому смена языка в настройках сразу
  перестраивает всё дерево (SnackBar при этом сбрасывается).
- Язык-зависимые списки (категории, стили «Удиви меня», подписи форматирования) —
  геттеры, а не константы, чтобы не «застывать» на языке первого обращения.

## 8. Серверная часть (черновик, не применена)

Расположена в `supabase/`, подробности — в `supabase/README.md`.

- `migrations/0001_init.sql`:
  - расширения `postgis`, `pgcrypto`;
  - таблицы `profiles`, `privacy_settings`, `user_homes`, `live_locations`,
    `location_consents`, `follows`, `xp_events`, `posts`, `comments`, `post_likes`,
    `saved_posts`, `routes`, `bikes`, `maintenance_items`, `trips`, `clubs`,
    `club_members`, `places`, `meets`, `meet_participants`, `chats`, `chat_members`,
    `messages`, `voice_rooms`, `voice_room_participants`, `quests`, `quest_progress`,
    `photo_quest_submissions`, `achievements`, `user_achievements`, `help_requests`,
    `help_responses`, `notifications`, `push_tokens`, `reports`;
  - RLS на всех таблицах; `xp` меняется только триггерами `xp_events`;
  - RPC: `update_my_location`, `stop_sharing_location`, `nearby_riders`,
    `set_my_home`, `clear_my_home`, `masked_home`, `submit_photo_quest`;
  - триггер `on_auth_user_created` создаёт профиль и приватные настройки.
- `functions/trip-assistant/index.ts` — Deno-функция: валидирует запрос, не принимает
  координаты, не отдаёт ключи; при отсутствии серверных секретов отвечает 503, чтобы
  клиент остался на локальном планировщике поездок.
- `config.toml` — конфигурация Supabase CLI.
- `env/example.json` — шаблон ключей для `--dart-define-from-file`.
- `migrations/0002_admin.sql` — черновик админки: таблицы `admin_users` (роль
  `moderator`/`admin`) и `admin_audit_log`, поля `is_blocked`/`blocked_reason`/
  `blocked_at` в `profiles`, функции `is_staff()`/`is_admin()`, RPC `admin_me`,
  `admin_stats`, `admin_list_reports`, `admin_resolve_report`, `admin_list_users`,
  `admin_set_user_blocked`, `admin_set_user_xp`, `admin_list_posts`,
  `admin_list_comments`, `admin_list_clubs`, `admin_list_places`, `admin_list_help`,
  `admin_list_rooms`, `admin_delete_entity`, `admin_list_audit`, RLS и гранты.
  Функции создаются до политик, которые на них ссылаются.

## 8.1 Веб-админка (`admin/`)

- Статические файлы без сборки: `index.html`, `styles.css`, `app.js`, `api.js`,
  `assets/`, `README.md`, `tests/` (mock Supabase + E2E для headless Edge).
- Клиент ходит только в Supabase Auth (`/auth/v1/token`, `/auth/v1/logout`) и
  `/rest/v1/rpc/admin_*` с **anon key** и JWT сотрудника. `service_role` не используется.
- Вход: Project URL + anon key + e-mail/пароль; access-токен и профиль — в
  `sessionStorage`, параметры подключения — в `localStorage`; при истечении токена —
  refresh. Если `admin_me()` вернул `null`, вход запрещён и показывается SQL для выдачи роли.
- Разделы: Дашборд (17 счётчиков + последние записи аудита), Жалобы (фильтры по статусу,
  взять в работу / принять меры / отклонить / переоткрыть, для поста/комментария —
  удаление), Райдеры (поиск, блокировка, XP — только `admin`), Контент (посты/комментарии,
  удаление), Сообщества (клубы, места, помощь, голосовые комнаты), Журнал, Настройки.
- Безопасность: весь пользовательский текст экранируется при выводе (проверено XSS-тестом),
  права и аудит — на сервере, себя заблокировать нельзя, ошибки PostgREST переводятся
  в понятные русские сообщения.
- Проверено: `node --check`, E2E против mock-Supabase (21 проверка). Не проверено:
  работа с живым проектом Supabase (миграции не применялись).

## 9. Сборка и CI

- Android: `android/app/build.gradle.kts` — `namespace`/`applicationId`
  `app.rideon.mobile` (не менялись при переименовании в TWIND); release **подписывается
  отладочным ключом** (заглушка до создания keystore). Прописаны разрешения INTERNET,
  ACCESS_COARSE_LOCATION, ACCESS_FINE_LOCATION. Иконки и сплэш — из `assets/branding/`
  (на этапе сборки иконок), фон `#0B0C10`; `android:label="TWIND"`.
- **Ассеты в APK:** `pubspec.yaml` включает только `assets/audio/` (3 трека) и шрифты.
  `assets/photos/` и `assets/branding/` в рантайме не загружаются: `CoverImage` рисует
  векторный паттерн (`_CoverPatternPainter`), `AppLogo` — векторную марку
  (`_TwindMarkPainter`); папки остаются в репозитории как исходники.
- iOS: `ios/Runner/Info.plist` — `TWIND`, `app.rideon.mobile`, описания разрешений
  (геолокация, микрофон, камера, фото), `ITSAppUsesNonExemptEncryption=false`;
  `project.pbxproj` — bundle id заменены на `app.rideon.mobile`; `AppIcon.appiconset` —
  19 PNG; `LaunchImage` и тёмный фон в `LaunchScreen.storyboard`. На Windows iOS-сборка
  невозможна (нужен macOS + Xcode).
- GitHub Actions:
  - `.github/workflows/android.yml` — форматирование, `flutter analyze`, `flutter test`,
    `flutter build apk --release`, артефакт APK + SHA-256;
  - `.github/workflows/ios.yml` — `flutter build ios --release --no-codesign` на macOS,
    архив `Runner.app` как артефакт (подписанный IPA требует сертификаты Apple).
  - Опциональный секрет `ENV_LOCAL_JSON` подставляет ключи сервисов при сборке.

## 10. Тестирование

- `test/logic_test.dart` — чистая логика: геометрия, генератор маршрутов, приватность,
  локализация (группа `localization`: словарь, аргументы, переключение языка).
- `test/controller_test.dart` — сценарии `AppController` на `MemoryStorage`:
  локальный аккаунт, лента и XP, подписки, поездки, фото-квесты через кастомный `Quest`
  (не найден / уже выполнен / нет остановки / вне геозоны / успех), гараж и
  обслуживание, приватность и дом, места (`setNearbyPlaces`, `placeById`), уведомления и
  жалобы, чаты/клубы/помощь/голосовые комнаты, маршруты, `resetUserData`, сохранение и
  загрузка репозитория, `state.next()`.
- `test/map_services_test.dart` — 5 юнит-тестов сервисов карты: мягкий отказ
  `LocationService` без GPS-плагина и `LocationResult`, фолбэк `RoutingService` на
  второй сервер и разбор дорожной геометрии, `null` + оценка по прямой при недоступности
  всех серверов, отбраковка битого ответа OSRM.
- `test/widget_test.dart` — 15 виджет-сценариев на телефонном вьюпорте 430×932 (DPR 3):
  10 вкладок дока, онбординг без демо-входа, локальный вход, полный сценарий регистрации
  (4 поля, переключение режимов, успех → `/feed`), форма входа/регистрации с эмуляцией
  открытой клавиатуры (`FakeViewPadding(bottom: 900)` — регистрация и ошибка входа без
  потери ввода), рендер всех вторичных маршрутов без исключений на пустом состоянии,
  редактирование профиля, уведомления «прочитать все», приватность и маска дома,
  переключение RU/EN; новые тесты карты с `FakeLocationService` / `FakeRoutingService`:
  автолокация и тайлы OSM (URL/fallback/фильтр/атрибуция), `permissionDeniedForever` →
  настройки → повтор, маршрут на карте → сохранение → `TWIND RIDE`, автолокация
  конструктора маршрута. Всего вместе с `logic_test.dart`, `controller_test.dart` и
  `map_services_test.dart` — 70 тестов.
- Форма входа/регистрации (`lib/features/auth/auth_screen.dart`): один `AppPage` с
  `resizeToAvoidBottomInset: true` и `SingleChildScrollView` внутри — без нижней панели и
  без ручного отступа `MediaQuery.viewInsets.bottom` (иначе клавиатура учитывалась бы
  дважды и форма схлопывалась). Контроллеры и `FocusNode` живут в `State`, ошибка
  показывается внутри формы, после успеха — `context.go('/feed')`.
- Визуальная проверка: временный golden-тест с реальными шрифтами снимал 12 экранов
  (`onboarding`, `register`, `home`, `maps`, `ride`, `quest`, `voice`, `garage`, `crew`,
  `clubs`, `wave`, `profile`); после просмотра тест и скриншоты удалены.
- Экраны с бесконечными анимациями (карта, голосовые комнаты, музыка) тестируются
  фиксированными `pump`-кадрами, без `pumpAndSettle`.
- `admin/tests/e2e.js` — E2E веб-админки против локального mock-Supabase (headless Edge +
  puppeteer-core, ставится во временную папку, не в проект): 21 проверка, включая отказ
  не-сотруднику, роли `admin`/`moderator`, действия, журнал, XSS и мобильный экран.
- На реальном Android-устройстве запуск не проверялся (в среде сборки нет телефона и
  эмулятора: аппаратная виртуализация недоступна).
