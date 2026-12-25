# TWIND — журнал прогресса

## 25 декабря 2026 · релиз 0.1.0+17: маркеры синхронизированы с камерой карты

- `lib/widgets/ride_map.dart`: удалён асинхронный `_projectMarkers()` с
  `toScreenLocationBatch`. У `MapLibreMap` включено `trackCameraPosition: true`,
  события `onCameraMove`/`onCameraIdle` обновляют `ValueNotifier<CameraPosition?>`;
  `_VectorMarkerOverlay` пересчитывает позиции маркеров и синей точки синхронно в
  каждом кадре движения камеры. Стиль OpenFreeMap, подложка, кнопки зума, линии,
  загрузка/ошибка и тапы не изменялись.
- `lib/core/utils/geo.dart`: добавлена `projectGeoPointToScreen()` — Web Mercator
  проекция, повторяющая формулу MapLibre Native (мир 512 px на zoom 0, масштаб
  `2^zoom`, центр вьюпорта, bearing, обёртка долготы).
- `test/map_services_test.dart`: 4 теста проекции маркеров.
- Проверено: `flutter analyze` — чисто, `flutter test` — 83 теста, `check_l10n.py` —
  `keys 1217 literals 1150 missing 0`; собран `releases/twind-v0.1.0+17-release.apk`
  (93 308 777 байт, SHA-256
  `3a317dd437e718fb27057b64cd35852da1dc614bbd06cdd6d5cea2a39f09739c`), проверены
  versionCode 17, пакет, `MainActivity` и подпись v2.
- Остаётся: проверить плавность маркеров при прокрутке/зуме на реальном телефоне;
  без устройства визуальная проверка нативного MapLibre невозможна.

## 25 декабря 2026 · релиз 0.1.0+16: тёмная векторная карта и новый логотип

- `lib/widgets/ride_map.dart`: убраны предварительная проверка стиля в Dart и
  автоматический откат на растровую OSM (из-за него +15 на телефоне выглядел как
  старая карта). `MapLibreMap` снова получает прямой URL тёмного стиля OpenFreeMap;
  во время загрузки показывается спиннер, при сбое через 25 секунд — карточка ошибки
  с кнопкой «Повторить». Сохранены зум-кнопки, маркеры и оверлеи.
- `lib/core/l10n/en_strings.dart`: строки «Загружаем карту…» и ошибки загрузки карты.
- Новый логотип: наклонная оранжевая лента «W» на тёмной плитке; обновлены
  `_TwindMarkPainter` в `lib/widgets/common.dart`, `assets/branding/*`, все
  Android-иконки, добавлены адаптивные `mipmap-anydpi-v26/ic_launcher*.xml` и PNG-слои,
  манифест переключён на `@mipmap/ic_launcher`/`@mipmap/ic_launcher_round`; старый
  `drawable/twind_launcher.xml` удалён. Добавлен `tools/generate_branding.py`.
- Проверено: `flutter analyze` — чисто, `flutter test` — 79 тестов, `check_l10n.py` —
  `missing 0`; собран `releases/twind-v0.1.0+16-release.apk` (93 308 777 байт,
  SHA-256 `c8e3fe4dfba2f5c9b8b893e51c3fd11cbe8215ad50a37dbdd2386a7d2130471d`),
  проверены versionCode 16, пакет, `MainActivity`, адаптивная иконка и подпись v2.
- Остаётся: проверка карты, иконки и логотипа на реальном телефоне; часть вторичных
  экранов ещё без стекла.

## 25 декабря 2026 · релиз 0.1.0+15: стекло на основных экранах

- Нижняя панель и боковое меню (`lib/features/shell/app_shell.dart`) получили
  градиент, акцентную рамку и свечение выбранного цвета; активный пункт бокового
  меню следует настройке цвета свечения.
- Круглые кнопки (`RoundIconButton`) переведены на стекло со свечением; карточки
  ленты (`PostCard`) — на `GlassPanel`; карточки чатов снова используют акцентную
  рамку стекла (оранжевая — только у непрочитанных).
- На карте на `GlassPanel` переведены плашки поиска/геолокации/скорости, панель
  маршрута, кнопки CREW/приватности и карточки «Рядом».
- Проверено: `flutter analyze` — чисто, `flutter test` — 81 тест, `check_l10n.py` —
  `missing 0`; собран `releases/twind-v0.1.0+15-release.apk` (93 126 879 байт,
  SHA-256 `e03b75266f58a0ed44cbd0124965ce27febe2fd482c457d3e67d99cb1e6ec4d5`),
  проверены versionCode 15, пакет, `MainActivity`, иконка и подпись v2.
- Остаётся: часть вторичных экранов (гараж, места, голосовые комнаты, помощь,
  уведомления и др.) ещё без стекла; проверка на реальном телефоне не выполнена.

## 25 декабря 2026 · релиз 0.1.0+14: защита карты от чёрного экрана

- Пользователь сообщил, что в +13 карта на телефоне чёрная, а стеклянное оформление
  видно не на всех экранах. Причина именно телефонного сбоя без устройства не
  подтверждена; OpenFreeMap отвечает с компьютера.
- В `lib/widgets/ride_map.dart` перед показом MapLibre приложение с устройства
  загружает стиль, TileJSON и проверяет реальный векторный тайл. При ошибке,
  таймауте или отсутствии сети автоматически включается проверенная растровая
  карта OpenStreetMap через `flutter_map` с резервным зеркалом. Пока идёт проверка,
  показывается спиннер; при смене темы старые ответы игнорируются.
- В `lib/app.dart` оболочка перестраивается только при изменении настроек
  оформления/языка, а не при каждом обновлении геопозиции или сообщений.
- Добавлены 3 теста загрузки стиля; `flutter test` — 81 тест, все прошли,
  `flutter analyze` — чисто, `check_l10n.py` — `missing 0`.
- Собран `releases/twind-v0.1.0+14-release.apk` (93 126 879 байт, SHA-256
  `ab945f1349e11a032cf6a6ccdfcacb4061482038f8b3db3f7b7c27813b501c1b`), проверены
  versionCode 14, пакет, `MainActivity`, иконка и подпись v2. На телефоне не проверялся.
- Не сделано: причина чёрной карты +13 на устройстве не установлена; стекло пока
  не применено к нижней панели и ряду карточек/экранов; серверные сервисы не подключены.
- Далее: проверка +14 на телефоне; при повторном сбое — скриншот, модель/версия
  Android и `adb logcat`; затем продолжить стеклянное оформление и проверить на устройстве.

## 24 декабря 2026 · релиз 0.1.0+9: карта и удаление музыки

- Добавлены светлая и тёмная темы плоской карты и локальный выбор маркера райдера:
  оранжевая стрелка или значок типа мотоцикла.
- Музыкальный экран, переходы к нему и три встроенных аудиофайла удалены.
- Проверено: `flutter analyze` — чисто, `flutter test` — 71 тест, `check_l10n.py` —
  `keys 1180 literals 1142 missing 0`; release APK и установщик `+8` собраны, `aapt2`
  подтвердил пакет, версию и `MainActivity`, тихая установка/удаление прошли с кодом 0.
- Проверка на реальном телефоне остаётся за пользователем.

## 24 декабря 2026 · релиз 0.1.0+7: спокойная схематичная подложка карты

- По скриншоту пользователя стало ясно, что рабочая карта перегружена деталями OSM.
- В `lib/widgets/ride_map.dart` подложка получила монохромный графитовый фильтр с низким
  контрастом и отдельную полупрозрачную вуаль. Векторные слои маршрута, маркеров и GPS
  остаются поверх подложки без затемнения.
- Добавлен регрессионный виджет-тест в `test/widget_test.dart`.
- Проверено: `flutter analyze` — чисто, `flutter test` — 71 тест, `check_l10n.py` —
  `missing 0`; release APK и установщик собраны, пакет и versionCode проверены через
  `aapt2`, тихая установка/удаление проверены. Проверка нового вида на телефоне ещё не выполнена.

## 24 декабря 2026 · передача эстафеты (`HANDOFF.md`) и `tools/check_l10n.py`

- **Зачем:** пользователь попросил зафиксировать в документации всё, что сделано и чего не
  сделано, чтобы передать проект другому ИИ без потери контекста и без повторения старых
  ошибок.
- **Добавлен [`HANDOFF.md`](../HANDOFF.md):** порядок входа для нового ИИ; паспорт проекта;
  подробности `0.1.0+6` по файлам; честный список несделанного (`C-10` — проверка на
  телефоне, `C-11` — другие райдеры, `C-12` — свой tile-сервер/офлайн, `C-13` — ведение по
  маршруту, `N-*`, `M-*`, `F-*`, `U-*`, `P1-*`, `P2-*`); правила проекта; технические
  грабли (CARTO-заглушка, OSM-тайлы и `User-Agent`, мутируемый `TileLayer.headers`, тёмный
  фильтр только на тайлы, камера `RideMap`, синяя точка только после реального GPS-фикса,
  OSRM из двух серверов и `estimate`, особенности тестов, OneDrive/Gradle, Inno Setup,
  порядок релиза); команды; состояние git/артефактов; приоритет следующих шагов.
- **Проверка локализации перенесена в репозиторий:** `tools/check_l10n.py` (относительные
  пути, код выхода 1 при пропущенных ключах). Временный
  `$env:TEMP\opencode\twind_tools\missing.py` больше не требуется. Ссылки на скрипт и
  `HANDOFF.md` добавлены в `AGENTS.md`, `ROADMAP.md`, `CHECKLIST.md`, `README.md`.
- **Исправлена неточность:** в `docs/ARCHITECTURE.md` число виджет-тестов было указано как
  27; фактически `test/widget_test.dart` — 15 сценариев (18 logic + 32 controller +
  5 map_services + 15 widget = 70). В `ROADMAP.md` уточнён состав тестов по файлам.
- **Проверки:** `python tools/check_l10n.py` → `keys 1180 literals 1142 missing 0`
  (exit 0); число тестов сверено по `test/*.dart` (70). `flutter analyze`/`flutter test`
  не перезапускались, т.к. Dart-код не менялся (последние прогоны после фикса синей точки:
  analyze — чисто, 71 тест прошли; APK/установщик `+6` собраны из этого же кода).
- **Готовый промт:** добавлен `HANDOFF_PROMPT.md` — текст для вставки в новую сессию
  ИИ (состояние, первые действия, C-10/N-*, ограничения, формат отчёта). Ссылки — в
  `HANDOFF.md`, `AGENTS.md`, `README.md`, `ROADMAP.md`.
- **Git:** коммит `docs: handoff guide for the next AI and repo-local l10n check`;
  затем отдельный коммит с `HANDOFF_PROMPT.md`.

---

## 24 декабря 2026 · версия 0.1.0+6 (починена карта)

### Причина

Пользователь сообщил: карта «не работает, не ищет геолокацию, не строит маршруты и не
видит пользователя на карте». Диагностика (чтение кода + живые запросы) выявила:

1. **Главная причина:** CARTO-тайлы `https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png`
   отвечают HTTP 200, но отдают картинку-заглушку ~2 КБ «API KEY REQUIRED —
   carto.com/basemaps/apikey». Подложка карты выглядела пустой/сломанной.
2. `MapScreen` не запрашивал геолокацию при открытии — только по кнопке; карта
   открывалась на Москве по умолчанию (`me.pos`), POI грузились по ней же.
3. `LocationService.currentPosition()` возвращал `null` на любую ошибку без причины,
   без запроса разрешения и без запасного определения (medium/last known).
4. На главной карте не было построения маршрута — только слой сохранённых маршрутов.
5. `RideMap` масштабировал зум через `minZoom` (0.9 → 12.15), перецентровывался на
   любое изменение `userPos`; атрибуция была перекрыта нижними панелями.
6. В конструкторе маршрутов «Старт от меня» ставил точку со сдвигом от центра Москвы,
   а не реальную позицию; OSRM не имел резервного сервера.

### Что сделано

- `lib/widgets/ride_map.dart`: тайлы `https://tile.openstreetmap.org/{z}/{x}/{y}.png`,
  `fallbackUrl` `https://tile.openstreetmap.de/{z}/{x}/{y}.png`, `User-Agent` из
  `PlacesService.userAgent`; `ColorFiltered` с тёмной матрицей (`kDarkMapFilter`)
  только на `TileLayer`; атрибуция «© OpenStreetMap contributors» с
  `attributionInsets`; `focus` / `focusNonce` / `focusZoom`; `fitAll` по `bounds`;
  камера не перецентрируется на каждое изменение `userPos`; изменяемая map для
  `NetworkTileProvider.headers` (иначе `TileLayer` падает на `const`-map).
- `lib/core/services/location_service.dart`: `LocationResult` (позиция или причина:
  `serviceDisabled`, `permissionDenied`, `permissionDeniedForever`, `timeout`,
  `unavailable`, признак `stale`); `locate()` — проверка GPS, запрос разрешения,
  high → medium → последняя известная позиция ≤30 мин; `openLocationSettings()` /
  `openAppSettings()`; `currentPosition()` и `positionStream()` сохранены;
  `locationServiceProvider`.
- `lib/core/services/routing_service.dart`: серверы
  `router.project-osrm.org/route/v1/driving/` и резерв
  `routing.openstreetmap.de/routed-car/route/v1/driving/`, таймаут 8 с, отбраковка
  битых ответов, кэш, `RouteResult.estimate` по прямой при недоступности,
  `routingServiceProvider`.
- `lib/features/map/map_screen.dart`: автолокация при открытии; карточка ошибки с
  «Настройки» / «Повторить» и повтором при возврате из настроек; фокус/зум на райдере,
  синяя точка только после реального GPS-фикса (не на Москве по умолчанию — чтобы не
  показывать ложную позицию при отказе в доступе), перезагрузка POI по новой позиции;
  планировщик маршрута на карте:
  «Маршрут» → «Старт от меня» / тап по карте / поиск → OSRM → линия, км/мин, бейдж
  «По дорогам OSRM» / «По прямой», «Повторить по дорогам OSRM», «Сохранить»
  (`createRoute`), «В RIDE» (`setActiveRoute` → `/ride`), «Отмена»/сброс.
- `lib/features/routes/route_create_screen.dart`: автолокация при открытии, «Старт от
  меня» от реальной позиции (без `offsetPoint`), `fitAll`/`bounds` по точкам/треку,
  кнопка «Найти меня», синяя точка только после реального фикса, сервисы через
  провайдеры.
- `lib/core/l10n/en_strings.dart`: +23 строки, всего 1180 записей.
- Тесты: `test/map_services_test.dart` (5) — fail-soft `LocationService` без плагина,
  `LocationResult`, фолбэк `RoutingService` на второй сервер, отказ всех серверов +
  оценка по прямой, битый ответ; `test/widget_test.dart` (+4) — автолокация/тайлы OSM,
  `permissionDeniedForever` → настройки → повтор, маршрут → сохранение → `TWIND RIDE`,
  автолокация конструктора; `pumpTwind` получил `overrides`, добавлены фейки
  `FakeLocationService` / `FakeRoutingService`. Итого 71 тест.
- Версия `0.1.0+6`: `pubspec.yaml`, `AppConfig.appVersion`, `installer/rideon.iss`
  (AppBuild 6, VersionInfo 0.1.0.6), `installer/RideOnPhoneInstall.cs`,
  `tools/build_installer.ps1`. Обновлены `CHECKLIST.md` (новые этапы «Карта»,
  «Навигация по меню», «Общение и мессенджер», «Лента новостей», «Уведомления»),
  `ROADMAP.md`, README, `releases/README.md`, `installer/README.md`,
  `docs/RELEASE_NOTES.md`, `TODO.md`, `AGENTS.md`, `docs/ARCHITECTURE.md`.

### Проверки

| Проверка | Результат |
| --- | --- |
| `flutter analyze` | **No issues found!** |
| `flutter test` | **71 тест, все прошли** (`All tests passed!`) |
| `missing.py` | `keys 1180 literals 1142 missing 0` |
| Тайлы OSM | `tile.openstreetmap.org/10/618/327.png` — 200, image/png, 33 888 байт; `tile.openstreetmap.de/10/618/327.png` — 200, image/png, 32 985 байт |
| OSRM | `router.project-osrm.org` — 200, `code=Ok`, 6,99 км / 13,7 мин, 337 точек; `routing.openstreetmap.de/routed-car` — 200, `code=Ok`, 337 точек (один транзиентный таймаут 20 с, затем 227/56 мс) |
| `flutter build apk --release` (`0.1.0+6`) | успешно (со второй попытки после `gradlew --stop` + удаления `build\app`): `releases/twind-v0.1.0+6-release.apk` — 65 184 999 байт (62,2 МБ), SHA-256 `655be76958928874595622b3a92dc56cd72e3aaf1c0b72970e278d5a37098b3b` |
| `aapt2` / `classes.dex` | `versionCode='6'`, `versionName='0.1.0'`, `app.rideon.mobile`, label `TWIND`, `launchable-activity app.rideon.mobile.MainActivity`; `Lapp/rideon/mobile/MainActivity;` в `classes.dex` |
| Установщик | `releases/TWIND-Setup-0.1.0+6.exe` — 27 966 652 байт (26,7 МБ), SHA-256 `410370833adcf4286bc715c0e98596002f8f7e287585a30182066cb0a1e49371` |
| Тихая установка/удаление | установка — код 0, встроенный `twind.apk` совпал по SHA-256 с релизным; `README.md` внутри — версии `+6`; удаление — код 0, каталог удалён |
| Запуск на Android-устройстве | **не проверялся** (нет устройства/эмулятора в среде сборки); проверяет пользователь |

### Замечания по среде (`0.1.0+6`)

- `flutter build apk --release` в OneDrive-папке снова упал с
  `java.nio.file.AccessDeniedException` на `mergeReleaseNativeLibs` — помогли
  `android\gradlew.bat --stop` и удаление `build\app`, затем сборка прошла за 47 с.
- `routing.openstreetmap.de` один раз не ответил за 20 с (таймаут), затем отвечал
  штатно; в приложении таймаут 8 с, основной сервер идёт первым, поэтому пользователь
  не блокируется.
- В `flutter test` HTTP-запросы возвращают 400, GPS-плагин бросает
  `MissingPluginException` — новые сервисы и экран карты обязаны (и теперь умеют)
  мягко деградировать; в тестах сервисы подменяются через Riverpod-overrides.
- `TileLayer` мутирует `tileProvider.headers` (`putIfAbsent('User-Agent', …)`) — нельзя
  передавать `const`-map, иначе `Unsupported operation: Cannot modify unmodifiable map`
  при сборке `RideMap`.
- Тайлы OSM требуют `User-Agent` и умеренной нагрузки (OSM Tile Usage Policy);
  встроенное предупреждение `flutter_map` об этом ожидаемо — для роста нужен свой
  tile-сервер/офлайн-тайлы.

---

## 24 декабря 2026 · Git, ROADMAP и CHECKLIST

- **Git.** Репозиторий инициализирован (`git init`, ветка `main`), добавлен
  `.gitattributes` (нормализация переводов строк, бинарные типы). Первый коммит фиксирует
  состояние `0.1.0+5`. Бинарники `releases/*.apk`/`*.exe` в git не входят (`.gitignore`),
  контрольные суммы и README — входят. Remote пока не создан.
- **ROADMAP.md** переписан в главный файл входа: «Пульс» (текущая версия, статус, где
  остановились, следующий шаг, блокеры), паспорт проекта, структура и ключевые решения,
  среда и команды, таблица релизов и артефактов, этапы 0–3, журнал сессий, риски, ссылки.
- **CHECKLIST.md** — операционный чек-лист: `P0` (сделано), `P1` релизный долг, `P2`
  серверные сервисы, `P3` продукт, `R` релизный чек-лист; статусы `[x]`/`[~]`/`[ ]`/`[!]`,
  «Пульс» и следующий шаг сверху.
- **AGENTS.md:** добавлено правило 0 — читать `ROADMAP.md`/`CHECKLIST.md` в начале сессии
  и обновлять их в конце; уточнены правила о проверках и git (ветка, бинарники, теги).
- **Проверки:** пользователь подтвердил стабильную работу `0.1.0+5` на телефоне;
  `flutter analyze` — No issues found (44.4 с); `flutter test` — 61 тест, все прошли;
  `missing.py` — `keys 1150 literals 1130 missing 0`; SHA-256 в документах совпадают с
  артефактами; `Lapp/rideon/mobile/MainActivity;` есть в `classes.dex` APK `+5`.
- **Где остановились / дальше:** выбрать `P3-1` — remote/CI/keystore (`P1-6…P1-8`) или
  проект Supabase (`P2-1`); по умолчанию P1 → P2.

---

## 23 декабря 2026 · версия 0.1.0+5 (исправлена форма входа/регистрации)

### Причина бага

Пользователь сообщил: на телефоне при вводе логина/пароля (и при регистрации) форма
«уезжает» вверх и пропадает, ввод начинается заново. В старой `AuthScreen` нижняя
панель (`bottom:` у `AppPage`) сама добавляла отступ `MediaQuery.viewInsets.bottom`
(высоту клавиатуры), хотя `Scaffold` с `resizeToAvoidBottomInset: true` уже уменьшал
экран на ту же высоту. При открытии клавиатуры на панель уходила почти вся высота,
область формы схлопывалась — поля уезжали вверх/скрывались, выглядело как сброс экрана
и повторный вход в форму.

### Что сделано

- `lib/features/auth/auth_screen.dart` переписана: поля, кнопка «Создать аккаунт» /
  «Войти», переключатель режима, баннер ошибки и текст правил находятся внутри одной
  прокручиваемой формы (`SingleChildScrollView`, `keyboardDismissBehavior.onDrag`),
  без нижней панели и без ручного отступа под клавиатуру. `resizeToAvoidBottomInset`
  остаётся `true` (по умолчанию у `AppPage`), поэтому `Scaffold` сам уменьшает высоту,
  форма прокручивается, контроллеры и введённые данные сохраняются.
- После первой неудачной попытки включается `AutovalidateMode.onUserInteraction`;
  ошибка входа показывается под полями в форме, к ней плавно прокручивается
  `ScrollController`; при отправке клавиатура скрывается (`FocusScope.unfocus`).
- Кнопка-«глаз» показывает/скрывает пароль; добавлены `AutofillGroup`,
  `autofillHints` (имя, никнейм, e-mail, новый/текущий пароль), `TextInputAction.next`
  и `FocusNode` для пароля, `onFieldSubmitted` отправляет форму с клавиатуры.
- При переключении «Уже есть аккаунт? Войти» / «Нет аккаунта? Создать» фокус
  снимается, переход — `context.go('/auth/login' | '/auth/register')`, после успеха —
  `context.go('/feed')`.
- В `en_strings.dart` добавлены «Показать пароль» → `Show password`,
  «Скрыть пароль» → `Hide password`; словарь — **1150 записей**, `missing.py`:
  `keys 1150 literals 1130 missing 0`.
- В `test/widget_test.dart` добавлены 2 теста с эмуляцией открытой клавиатуры
  (`tester.view.viewInsets = FakeViewPadding(bottom: 900)`):
  - регистрация: форма не исчезает, введённые данные сохраняются, кнопка доступна
    прокруткой и создаёт аккаунт → `/feed` (`Иван Райдер`);
  - вход с неверным паролем: ошибка «Неверный e-mail или пароль» показана в форме,
    e-mail не потерян.
- Версия поднята до `0.1.0+5` (`pubspec.yaml`, `AppConfig.appVersion`,
  `installer/rideon.iss` — AppBuild 5 / VersionInfo 0.1.0.5, `installer/RideOnPhoneInstall.cs`,
  `tools/build_installer.ps1`); файлы `+4` удалены из `releases/`.

### Проверки

| Проверка | Результат |
| --- | --- |
| `flutter analyze` | **No issues found!** (46.1 с) |
| `flutter test` | **61 тест, все прошли** (`All tests passed!`) |
| `flutter build apk --release` (`0.1.0+5`) | успешно: `releases/twind-v0.1.0+5-release.apk` — 65 070 311 байт (62,1 МБ), SHA-256 `15b46cea8828b1d4484bfc2231a98507e9675fd18b8b7b0efa6f65c253535613` |
| Разбор APK (`aapt2`) | `package name='app.rideon.mobile' versionCode='5' versionName='0.1.0'`, `application-label:'TWIND'`, `launchable-activity: app.rideon.mobile.MainActivity` |
| `TWIND-Setup-0.1.0+5.exe` | успешно: 27 924 555 байт (26,6 МБ), SHA-256 `ecc6f18cbcc7f6f4db3bf99e5a9d5369d2d1733a02bc8df86042abcaf17c3c35` (пересобран после обновления встроенных `README.md`) |
| Тихая установка/удаление установщика | установка — код 0, `twind.apk` внутри совпал по SHA-256 с релизным APK; удаление — код 0, каталог удалён |
| Запуск на реальном Android-устройстве/эмуляторе | **не проверялся** (нет устройства/эмулятора); причина бага подтверждена по коду и воспроизведена в тесте с эмуляцией клавиатуры |

### Замечания по среде (0.1.0+5)

- При пересборке установщика ISCC упал с `EndUpdateResource failed ... (110)` — помогло
  удаление каталога `installer\build` и повторный запуск `tools\build_installer.ps1`.
- `flutter build apk --release` в OneDrive-папке снова потребовал `gradlew --stop` и
  удаления `build\app` (как и в `+4`).
- `flutter analyze` и `flutter test` из каталога `C:\Users\Lexon\.config\opencode` не
  находят `pubspec.yaml` — запускать только из корня проекта `...\RIDEON`.

---

## 22 декабря 2026 · версия 0.1.0+4 (готовый продукт без демо)

### Что сделано

- **Удалён весь демо-контент.** `lib/data/seed.dart` удалён; `lib/data/defaults.dart`
  (`buildInitialState()`) создаёт только локальный профиль `me`, настройки, каталог из
  4 квестов и 10 достижений (прогресс 0, кроме стартового достижения) и пустые
  коллекции. Из моделей/контроллера/UI убраны `isDemo`, `demoMode`, `enterDemo`,
  `resetDemoData`, `DemoBadge`, «демо-режим», демо-симуляция поездки, демо-проверка
  квеста, «Демо-дом», «В ЭФИРЕ · ДЕМО». Онбординг предлагает только «Создать аккаунт» /
  «Войти»; регистрация/вход — локальные, пароль хранится хешем с солью.
- **Локализация RU/EN.** `tr(String ru, [List<Object?>? args])` в
  `lib/core/l10n/l10n.dart`, английский словарь `lib/core/l10n/en_strings.dart` —
  **1148 записей** (скрипт `missing.py`: `keys 1148 literals 1128 missing 0`). Все
  видимые строки в 49 файлах обёрнуты в `tr(...)`; язык-зависимые списки сделаны
  геттерами; `format.dart` учитывает язык; переключение языка в настройках пересоздаёт
  поддерево через `KeyedSubtree` без перезапуска. Убраны устаревшие «демо»- и
  «офлайн»-строки словаря, исправлены переводы (`Лента → Feed`, `Публикация → Post`,
  «планировщик» → planner и др.).
- **Реальная карта.** `RideMap` переписан на `flutter_map: ^8.4.0` +
  `latlong2: ^0.10.1`: тайлы OpenStreetMap/CARTO (тёмная тема), маркеры с явными
  размерами/выравниванием, полилинии, `MapController`, `MarkerLayer`, `PolylineLayer`,
  `onTapGeo`, атрибуция OSM/CARTO; API (`RideMap`, `RideMarker`, `RidePolyline`,
  `GeoBounds`, `MapPin`) сохранён. На карте: реальные POI из `state.places`, поиск
  Nominatim, кнопка GPS, перецентровка, слои, динамический подзаголовок.
- **Реальные места.** `PlacesService` (Overpass API: 3 зеркала — `overpass.openstreetmap.fr`,
  `overpass-api.de`, `maps.mail.ru`; 8 категорий; до 16 мест на категорию; кэш 10 минут;
  дедупликация in-flight; `User-Agent: TWIND/0.1.0 (app.rideon.mobile)`), рейтинги = 0
  (нет выдуманных звёзд), адрес/часы/телефон/сайт/кухня/описание из тегов OSM.
  `PlacesController` (`placesProvider`) грузит места вокруг позиции и публикует их в
  `AppState.places` через `AppController.setNearbyPlaces` (заменяет `osm_*`, сохраняет
  пользовательские). Экраны `places_screen.dart` и `place_detail_screen.dart` показывают
  загрузку/ошибку/повтор и атрибуцию.
- **Реальная маршрутизация.** `RoutingService` (OSRM `router.project-osrm.org`, до 24
  точек, кэш, таймаут 16 с, фолбэк `RouteResult.estimate` по прямой). `GeocodingService`
  (Nominatim, `accept-language` ru/en, viewbox вокруг позиции, таймаут 15 с).
  `AppController.createRoute` принимает `distanceKm`/`durationMin`. Конструктор
  маршрутов запрашивает дорожную геометрию кнопкой и автоматически при сохранении,
  «Удиви меня» — асинхронно привязывает к дорогам, помощник поездок — OSRM по дням,
  планировщик работает без сохранённых маршрутов. Статус «по дорогам / по прямой».
- **Честные статусы сервисов.** Supabase, LiveKit, push, серверный ИИ — «не подключено»
  (нужны ключи/проект); опциональная конфигурация через `--dart-define` сохранена.
- **Исправления UI/моделей по тестам.**
  - `TagPill` — `Flexible` + `ellipsis`; онбординг — `Expanded`/`Align` вместо `Spacer`
    (устранён overflow 21 px).
  - Маркеры `RideMap` — фиксированные боксы 64×64 и `Align` внутри (устранён overflow
    15 px в `MapPin`).
  - `Chat`, `Meeting`, `VoiceRoom` — изменяемые списки по умолчанию вместо `const []`
    (исправлено `Cannot add to an unmodifiable list`).
- **Тесты переписаны** под чистое состояние: `test/controller_test.dart`,
  `test/logic_test.dart` (+ группа `localization`), `test/widget_test.dart`
  (онбординг без демо-входа, регистрация через UI, 10 вкладок, все вторичные маршруты на
  пустом состоянии, редактирование профиля, уведомления, приватность/маска дома,
  переключение RU/EN).
- **Версия и релизы.** `pubspec.yaml` — `0.1.0+4` (`versionCode 4`),
  `AppConfig.appVersion`, сценарий Inno Setup и скрипт установщика обновлены. Старые
  файлы `+3` удалены из `releases/`.

### Проверки

| Проверка | Результат |
| --- | --- |
| `flutter analyze` | **No issues found!** |
| `flutter test` | **59 тестов, все прошли** (`All tests passed!`) |
| `flutter build apk --release` (`0.1.0+4`) | успешно: `releases/twind-v0.1.0+4-release.apk` — 65 004 779 байт (62,0 МБ), SHA-256 `bdfa40ee95f563ea991749525d6f751b0d1d2f5094596c6edb535db739300eaf` |
| Разбор APK (`aapt2` + `dexdump`) | `package name='app.rideon.mobile' versionCode='4' versionName='0.1.0'`, `application-label:'TWIND'`, `launchable-activity: app.rideon.mobile.MainActivity`, класс `Lapp/rideon/mobile/MainActivity;` в `classes.dex`, ABI arm64-v8a/armeabi-v7a/x86_64, minSdk 24, targetSdk 36 |
| `TWIND-Setup-0.1.0+4.exe` (Inno Setup 6.7.3 + `csc.exe`) | успешно: 27 914 896 байт (26,6 МБ), SHA-256 `9baeb1e944f903c86cd9251422058335e9a3f944161e653b2b44ac71e426243c` |
| Тихая установка/удаление установщика | установка — код 0, `twind.apk` внутри совпал по SHA-256 с релизным APK; удаление — код 0, каталог удалён |
| Живые запросы сервисов из среды разработки | Nominatim `search` — 200; OSRM `route/v1/driving` — 200; Overpass `overpass.openstreetmap.fr` — 200 (данные по Москве); fallback `overpass-api.de` — 502, `maps.mail.ru` — таймаут (поэтому они запасные) |
| Запуск на реальном Android-устройстве/эмуляторе | **не проверялся** (нет устройства/эмулятора) |

### Замечания по среде

- Сборка APK снова упала на удалении `build\app\intermediates\flutter\release\native_assets`
  (блокировка файлов в OneDrive-папке); помогло `gradlew --stop`, удаление `build\app` и
  пересборка.
- `C:\dev\tools\innosetup` отсутствовал при пересборке — Inno Setup 6.7.3 переустановлен
  через `winget install --id JRSoftware.InnoSetup --location C:\dev\tools\innosetup`.

### Известные ограничения

- Запуск на устройстве не проверен; release APK подписан отладочным ключом.
- Supabase, LiveKit, push, серверный ИИ не подключены — только честные статусы и
  опциональные `--dart-define`.
- Публичные Overpass/OSRM/Nominatim могут быть недоступны или ограничивать частоту
  запросов; приложение показывает ошибку/повтор или рассчитывает маршрут по прямой.
- Камера/галерея не подключены; iOS IPA требует macOS + Xcode.

## 21 декабря 2026 · версия 0.1.0+3 (TWIND)

### Что сделано

- **Брендинг.** `RIDEON → TWIND` в 32 Dart-файлах, `AndroidManifest.xml` (`android:label`),
  `ios/Runner/Info.plist` (`CFBundleDisplayName`/`CFBundleName`), установщике Windows.
  `package`/`applicationId`/`namespace` и имя БД `rideon.db` не менялись.
- **Названия разделов.** `TWIND HOME`, `TWIND MAPS`, `TWIND QUEST`, `TWIND VOICE`,
  `TWIND GARAGE`, `TWIND CREW`, `TWIND CLUBS`, `TWIND WAVE`, `TWIND RIDE`,
  `TWIND PROFILE`, а также `TWIND POINTS`, `TWIND MUSIC`, `TWIND EVENTS`, `TWIND SOS`,
  `TWIND PRO`, `TWIND RECAP`, `TWIND AI`. В `music_library.dart` и `music_screen.dart`
  `TWIND Sound` заменён на `TWIND MUSIC`.
- **Логотип.** Оригинальная векторная марка TWIND (`_TwindMarkPainter`: «W» из двух
  штрихов + пунктир дороги) рисуется кодом в `AppLogo`; PNG-ассеты больше не нужны
  в рантайме. Исходники логотипа и иконки — в `assets/branding/`.
- **Исправление регистрации.**
  - Причина «отката»: онбординг и переключатель «Вход/Регистрация» использовали
    `pushReplacement`, поэтому регистрация не открывалась/закрывалась сразу.
  - Решение: переходы через `context.go('/auth/register')` и `context.go('/auth/login')`;
    онбординг — явные кнопки «Создать аккаунт» / «Войти» / «Попробовать без регистрации».
  - Покрыто виджет-тестом: 4 поля, переключение режимов, успешная регистрация → `/feed`.
- **Карта (`ride_map.dart`).**
  - Причина: первичная трансформация/размеры не были готовы к первому кадру
    `InteractiveViewer`, отсутствовали проверки финитности размеров и клампинг фокуса.
  - Решение: синхронная первичная инициализация до создания `InteractiveViewer`,
    post-frame refit при изменении размера/`focus`/`userPos`/`minZoom`, защита от
    нефинитных и неположительных размеров, клампинг фокуса, фон через `ColoredBox`.
- **Строгий деловой интерфейс.**
  - Уменьшены радиусы, тени, размеры кнопок; `GlassPanel` без `BackdropFilter`.
  - `CoverImage` переписан как плоский векторный паттерн (`_CoverPatternPainter`),
    без `Image.asset`; `assets/photos/` и `assets/branding/` исключены из `pubspec.yaml`
    (в рантайме не используются), это уменьшило APK примерно на 3,2 МБ.
  - `PostCard`: удалён крупный блок `AspectRatio(4/5)` с обложкой, оставлена компактная
    строка места.
  - Профиль: убран hero-блок 148 px с обложкой, оставлена строгая карточка с бейджем
    `TWIND`.
  - Онбординг переписан без изображений: заголовок, 4 строки возможностей, кнопки.
- **10 основных экранов и плавные переходы.**
  - `ShellRoute` с 10 вкладками: `/feed`, `/map`, `/ride`, `/quests`, `/voice`, `/garage`,
    `/who-rides`, `/clubs`, `/music`, `/profile`; вторичные маршруты — вне shell.
  - `AppShell`: двухрядный док 5×2 на телефоне, боковой рейл на ширине ≥ 840 px,
    плавное переключение — `_AnimatedContent` (fade + сдвиг) поверх одного
    `navigator-child` без дублирования `GlobalKey`.
- **Заставка и иконки платформ.** Новый логотип TWIND также применён к `android/.../launch_logo.png`,
  всем 19 размерам `ios/.../AppIcon.appiconset` и `LaunchImage` 1x/2x/3x (раньше оставалась
  старая «R»-иконка RIDEON). `tools/generate_assets.py` обновлён: `make_icon`/`make_splash`
  теперь рисуют марку TWIND, а не «R».
- **Тесты.** `test/widget_test.dart`: 8 тестов (10 вкладок дока, вход, полный сценарий
  регистрации, вторичные маршруты, пустые состояния, редактирование профиля,
  уведомления, приватность). Итого с `logic_test.dart` и `controller_test.dart` — 50.

### Проверки

| Проверка | Результат |
| --- | --- |
| `flutter analyze` | **No issues found!** |
| `flutter test` | **50 тестов, все прошли** (`All tests passed!`) |
| `flutter build apk --release` (`0.1.0+3`) | успешно: 62 049 482 байт (59,2 МБ), SHA-256 `6eda891c11855d899e2f57fc309d0269b4453570737463d1d5700f207ebfb097` |
| Разбор APK (`aapt` + `classes.dex`) | `versionCode='3'`, `versionName='0.1.0'`, `application-label:'TWIND'`, `launchable-activity: app.rideon.mobile.MainActivity`, класс `Lapp/rideon/mobile/MainActivity;` присутствует |
| `TWIND-Setup-0.1.0+3.exe` (Inno Setup 6.7.3 + `csc.exe`) | успешно: 27 019 156 байт (25,8 МБ), SHA-256 `47b1bd5f1aa2acfb06986c8edcc8052477cd8e2ef5b4b5605688df52b675bb15` |
| Визуальные golden-скриншоты (`test/previews/`, временный тест) | сняты 12 экранов (onboarding, register, home, maps, ride, quest, voice, garage, crew, clubs, wave, profile), просмотрены; временные тест и папка удалены |
| Запуск на реальном Android-устройстве | **не проверялся** (нет подключённого устройства/эмулятора) |

### Замечания по среде

- Сборка APK сначала падала с `AccessDeniedException` на удалении старых каталогов
  `build/app/intermediates` (блокировка файлов в OneDrive-папке) — помогло удаление
  `build/app` и пересборка; код приложения тут ни при чём.
- Inno Setup 6.7.3 переустановлен в `C:\dev\tools\innosetup` через
  `winget install JRSoftware.InnoSetup`.
- Файлы `RIDEON-Setup-0.1.0+2.exe` и `rideon-v0.1.0+2-release.apk` удалены из `releases/`
  как устаревшие.

## 20 декабря 2026 · версия 0.1.0+2 и веб-админка

> Раздел сохранён как история; актуальные артефакты — `0.1.0+5` (см. выше).

### Исправление запуска на Android

- **Причина:** в `0.1.0+1` `MainActivity` была объявлена в пакете `app.rideon.rideon`
  (`android/app/src/main/kotlin/app/rideon/rideon/MainActivity.kt`), а
  `applicationId`/`namespace` и манифест (`android:name=".MainActivity"`) — в
  `app.rideon.mobile`. Лаунчер открывал `app.rideon.mobile.MainActivity`, которой не
  существовало, поэтому приложение не запускалось. Разбор APK `+1` подтвердил:
  `launchable-activity: name='app.rideon.mobile.MainActivity'`, а в `classes.dex`
  класса `app.rideon.mobile.MainActivity` не было (был только `app.rideon.rideon.MainActivity`).
- **Исправлено:** `MainActivity.kt` перенесён в
  `android/app/src/main/kotlin/app/rideon/mobile/MainActivity.kt` (`package app.rideon.mobile`),
  `pubspec.yaml` — `0.1.0+2` (`versionCode 2`).
- **Проверка APK `+2`** (`aapt2`, `dexdump`, `apksigner`):
  `launchable-activity: app.rideon.mobile.MainActivity`, `classes.dex` содержит
  `Lapp/rideon/mobile/MainActivity;`, ABI arm64-v8a/armeabi-v7a/x86_64,
  minSdk 24 / targetSdk 36, подпись — Android Debug (`CN=Android Debug`).
- **Честно:** на реальном телефоне/эмуляторе запуск не проверялся — устройства нет,
  аппаратная виртуализация (`VirtualizationFirmwareEnabled`) = False, AVD не создан.
  Проверки — статические (сборка, тесты, разбор APK).
- Пересобран установщик: `RIDEON-Setup-0.1.0+2.exe` (Inno Setup 6.7.3 + `csc.exe`;
  временный OutputDir `installer/build/out`, затем копирование в `releases/`). Файлы `+1`
  удалены из `releases/`.

### Веб-админка (`admin/`)

- Статическая панель без сборки: `index.html`, `styles.css`, `api.js`, `app.js`,
  `assets/` (шрифты, иконка), `README.md`, `tests/mock-supabase.js`, `tests/e2e.js`.
- Вход через Supabase Auth (`/auth/v1/token?grant_type=password`) по Project URL +
  **anon key** + e-mail/пароль сотрудника; сессия в `sessionStorage`, refresh-токен при
  истечении; `admin_me()` → не-сотруднику вход запрещён с показом SQL для выдачи роли.
- Разделы: Дашборд, Жалобы (фильтры, взять в работу / принять меры / отклонить /
  переоткрыть, комментарий модератора; для поста/комментария «принять меры» удаляет
  объект), Райдеры (поиск, блок/разблокировка с причиной, ручной XP — только `admin`),
  Контент (посты/комментарии, удаление), Сообщества (клубы, места, помощь, голосовые
  комнаты), Журнал, Настройки.
- Серверная часть: `supabase/migrations/0002_admin.sql` — таблицы `admin_users`,
  `admin_audit_log`, поля блокировки в `profiles`, `is_staff()`/`is_admin()`,
  RPC `admin_*`, RLS/гранты. Порядок исправлен: функции создаются до политик, которые
  на них ссылаются. **Миграция не применялась к живому Supabase** — черновик.

### Проверки

| Проверка | Результат |
| --- | --- |
| `flutter analyze` (после смены версии/пакета Kotlin) | см. актуальный прогон ниже |
| `flutter test` | **49 тестов, все прошли** |
| `flutter build apk --release` (`0.1.0+2`) | успешно, 65 246 532 байт (62,2 МБ), SHA-256 `1d0c868270548ea54c8fdd57c888c3516517145aa029960fa66b3d72668f5968` |
| `RIDEON-Setup-0.1.0+2.exe` | 29 966 789 байт (28,6 МБ), SHA-256 `8a72a49b074cd55b9966cc5363c33a6bfb3cc7adb3db87394d067f7bc41ae54d` |
| Тихая установка/удаление установщика | код 0; установленный `rideon.apk` совпал по SHA-256 с релизным; помощник запускается, окно закрывается штатно |
| `node --check admin/api.js admin/app.js admin/tests/*.js` | без ошибок |
| E2E админки (headless Edge + mock Supabase, `admin/tests/e2e.js`) | **21 проверка пройдена**, ошибок JS нет |
| Админка на живом Supabase | **не проверялось** (проект не создан) |

E2E покрывает: валидацию полей, неверный пароль, отказ не-сотруднику с SQL, вход
`admin` и `moderator`, дашборд/счётчики/бейдж жалоб, удаление поста из жалобы,
отклонение и переоткрытие жалобы, поиск/блокировку/XP райдера, удаление постов,
комментариев, клуба, места, заявки помощи и голосовой комнаты, журнал, маскировку
anon key, сохранение сессии после перезагрузки, отказ сервера `ADMIN_REQUIRED` для
модератора, выход, мобильный экран 390px и отсутствие XSS.

## 20 декабря 2026 · версия 0.1.0+1 (заменена на 0.1.0+2)

> Файлы `+1` удалены как не запускавшиеся на Android; актуальные артефакты — в разделе
> выше. Ниже сохранена история первой сборки.

### Среда

- Windows 11, PowerShell 5.1 (ru-RU).
- Установлено и проверено:
  - Flutter 3.50.3 / Dart 3.14.3 — `C:\dev\sdk\flutter`;
  - OpenJDK 17.0.21.1 — `C:\dev\tools\jdk17\jdk-17.0.21.1+2`;
  - Android SDK — `C:\dev\sdk\android` (platform-tools, platforms android-35/36, build-tools 36.0.0, NDK r28c, licenses приняты);
  - переменные окружения `JAVA_HOME`, `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `PATH` настроены.
- Chrome/Visual Studio отсутствуют — для Android/iOS-сборки не требуются.
- Gradle 9.5.0 wrapper закэширован; плагины Android Gradle 9.1.1 / Kotlin 2.4.10 скачаны при первой сборке.

### Сделано

1. **Проект и документы.** Структура `lib/core|data|state|features|widgets`, `test/`, `supabase/`,
   `docs/`, `releases/`, `tools/`. Написаны `AGENTS.md`, `ROADMAP.md`, `TODO.md`, этот журнал,
   `docs/ARCHITECTURE.md`, `docs/DESIGN_SYSTEM.md`, `docs/RELEASE_NOTES.md`, `releases/README.md`.
2. **Ассеты.** 12 оригинальных обложек (`assets/photos/cover_01..12.jpg`), 3 инструментальных
   трека WAV, иконка 1024/512, сплэш 1152, шрифты Manrope / Unbounded / JetBrains Mono.
   Скрипты генерации — `tools/generate_assets.py`, `tools/generate_music.py`.
3. **Дизайн-система.** `AppColors`, `AppText.display/body/mono`, тема Material 3, стеклянные
   поверхности, тёмный статус-бар, переходы FadeForwards.
4. **Данные.** Модели с JSON-сериализацией, SQLite-хранилище документов (`docs`), репозиторий с
   очередью записи, полный демо-сид (10 райдеров, 8 постов, 8 мест, 7 маршрутов, 6 поездок,
   4 клуба, 6 чатов, 3 голосовые комнаты, квесты, достижения, гараж, помощь, встречи,
   уведомления).
5. **Логика.** `AppController` (Riverpod `Notifier`): auth/демо, профиль, лента, реакции,
   комментарии, подписки, поездки, GPS-запись, маршруты и «Удиви меня», гараж и обслуживание,
   квесты (включая фото с остановкой и геозоной), достижения/XP, клубы, чаты, голосовые комнаты,
   музыка, помощь, встречи, уведомления, жалобы, приватность и дом.
6. **Экраны (38 маршрутов).** Онбординг, вход/регистрация, лента, пост, композер, «Кто катает?»,
   карта, RIDE MODE, поездка, статистика, маршруты (список/детали/создание/«Удиви меня»), места,
   гараж, мотоцикл, квесты, достижения, клубы, клуб, чаты, чат, голосовые комнаты, комната,
   музыка, помощь (список/создание/детали), помощник, уведомления, настройки, приватность,
   профиль, редактирование профиля, профиль райдера, модалка жалобы.
7. **Платформы.**
   - Android: `applicationId`/`namespace` `app.rideon.mobile`, разрешения геолокации и интернета,
     иконки mdpi…xxxhdpi, тёмный сплэш, `values-v31` splash screen.
   - iOS: bundle id `app.rideon.mobile`, `CFBundleDisplayName RIDEON`, описания разрешений,
     19 иконок AppIcon, LaunchImage 1x/2x/3x, тёмный LaunchScreen.
8. **Серверный черновик.** `supabase/migrations/0001_init.sql` (PostGIS, 35 таблиц, RLS + 85 политик, XP-леджер,
   RPC `update_my_location`, `stop_sharing_location`, `nearby_riders`, `set_my_home`,
   `clear_my_home`, `masked_home`, `submit_photo_quest`), `supabase/config.toml`,
   `supabase/functions/trip-assistant/index.ts` (Deno, без секретов), `supabase/README.md`,
   `env/example.json`.
9. **CI.** `.github/workflows/android.yml` (format check, analyze, test, release APK + SHA-256),
   `.github/workflows/ios.yml` (macOS, `flutter build ios --release --no-codesign`, архив).
10. **Тесты.** 49 тестов: чистая логика, сценарии контроллера, виджет-смоук всех маршрутов,
    пустые состояния, форма профиля, уведомления, приватность и маска дома.

### Проверки (фактические результаты)

| Команда | Результат |
| --- | --- |
| `flutter analyze` | **No issues found!** (0 ошибок, 0 предупреждений, 0 info; deprecated-импорт Material намеренно подавлен в `analysis_options.yaml`) |
| `flutter test` | **49 тестов, все прошли** (`All tests passed!`) |
| `dart format lib test` | 66 файлов, форматирование применено |
| `flutter analyze` (актуальный прогон после `+2`) | **No issues found!** |
| `flutter test` (актуальный прогон после `+2`) | **49 тестов, все прошли** (`All tests passed!`) |
| `flutter build apk --release` (`+1`) | успешно: `app-release.apk` 65 004 542 байт (62,0 МБ), подпись — Android Debug; **не запускался на Android** (см. раздел выше) |
| `flutter build apk --release` (`+2`) | успешно: 65 246 532 байт (62,2 МБ); `launchable-activity` и класс в `classes.dex` проверены |

### Найденные и исправленные проблемы

- Переполнение `Row` в карточке клуба и строке уведомления на узком экране — заменено на
  `Expanded`/`Wrap`; добавлены виджет-тесты на телефонном вьюпорте 430×932.
- Шапка композера поста переполнялась — имя и подпись обёрнуты в `Expanded` с `ellipsis`.
- Тесты контроллера: инициализация notifier до вызова методов, корректные параметры
  `createHelp`, `submitReport`, однократные награды за обслуживание и отклик на помощь,
  порядок уведомлений при поездке.
- `sendMessage` теперь реально начисляет +1 XP (ранее `Xp.chatMessage` не использовался).
- `AppRepository.load()` ждёт очередь записи, чтобы чтение сразу после действия было
  консистентным.

### Артефакты

- Проект: `C:\Users\Lexon\OneDrive\Desktop\RIDEON` (перенесён с `C:\Users\Lexon\rideon`
  20.12.2026; временные каталоги сборки `build/`, `.dart_tool/`, `android/.gradle` удалены
  перед переносом, чтобы не синхронизировать 1 ГБ кэша через OneDrive; `flutter pub get`
  и `flutter analyze` в новой папке прошли без замечаний).
- APK: `releases/rideon-v0.1.0+1-release.apk` — 65 004 542 байт (62,0 МБ),
  SHA-256 `f7605ee8514fed2c1ab8ce515e31c26d809636debaa952658ede8688ecbbce8f`
  (контрольная сумма также в `releases/rideon-v0.1.0+1-release.apk.sha256`).
- Установщик для Windows: `releases/RIDEON-Setup-0.1.0.exe` — 29 732 056 байт (28,4 МБ),
  SHA-256 `f664627fa33f3b95b7d560c1de6b69236ba80248227227e9fd4b21c234c0f349`
  (собран Inno Setup 6.7.3 + `csc.exe`; исходники — `installer/`, сборка —
  `tools/build_installer.ps1`).
  - Проверено: тихая установка (`/VERYSILENT`) в тестовый каталог — код 0, все файлы
    на месте; запуск `RideOnPhoneInstall.exe` — окно открывается и закрывается без
    ошибок, `adb kill-server` при выходе; тихое удаление — каталог удалён полностью.
  - С реальным Android-телефоном установка по USB не проверялась (телефон не был
    подключён к сборочной машине).
- iOS: проект подготовлен; сборка IPA на Windows невозможна, CI-workflow готов.

### Известные ограничения (честно)

- Нет подключённого сервера: Supabase/Auth/Storage/Realtime, MapLibre, LiveKit, push и ИИ —
  черновики или конфигурация. Все соответствующие экраны показывают честный статус.
- Голосовые комнаты не передают звук, комнаты не становятся live.
- Сообщения в чатах не доставляются другим людям, хранятся только на устройстве.
- Жалобы сохраняются локально (`local_pending`), очередь модерации отсутствует.
- Release APK подписан **отладочным ключом** — для публикации нужен собственный keystore.
- iOS IPA требует macOS + Xcode + сертификат Apple Developer.
- Камера/галерея не подключены: в постах и фото-квестах используются 12 встроенных обложек.
# 24.12.2026 — начало переработки MAPS/RIDE

Добавлены настройки стеклянных панелей и свечения, локальное сохранение и тест
сериализации. Analyze, 77 тестов, l10n и debug APK прошли; остальные экраны и
серверные мотопересечения требуют дальнейшей работы.

25.12.2026: карта после входа, навигация Карта/Общение/Профиль, разделение чатов,
входы к гаражу и записи, скрыты основные входы ИИ и квестов, новый векторный знак.
Analyze, 76 тестов, l10n и debug APK — успешно; остальные этапы S-1…S-7 не завершены.

Пользователь одобрил вид векторной карты `+11`. Добавлены кнопки увеличения и
уменьшения; analyze, 77 тестов, локализация и debug APK прошли. Кнопки на телефоне
не проверялись. Следующий этап — навигация и меню.

Основной MAPS переведён на MapLibre/OpenFreeMap, исходный проект скопирован из
OneDrive в `C:\dev\TWIND`. Нативная карта на телефоне пока не проверена; стандартные
виджет-тесты работают с резервным flutter_map и не подтверждают MapLibre.
Release APK `+11` собран в новой папке, aapt2 подтвердил пакет и versionCode,
apksigner подтвердил подпись v2; реальный Android ещё не проверен.

Собран release APK `0.1.0+10` с локальным Supabase-конфигом для проверки на телефоне.
`aapt2`: versionCode 10, пакет `app.rideon.mobile`, launchable activity подтверждены;
SHA-256 записан в `releases/twind-v0.1.0+10-release.apk.sha256`.

Подготовка бесплатного Supabase: добавлен SDK, необязательная HTTPS-инициализация и
тесты отсутствующей/ошибочной конфигурации. Analyze, 76 тестов, l10n — успешно;
debug-сборка упала с `AccessDeniedException` OneDrive в `mergeDebugResources`.
Общий аккаунт и доставка не реализованы, проект не подключён.

Добавлено локальное удаление отдельных сообщений и чатов с подтверждением. Проверены
analyze, 74 теста, локализация missing 0 и debug APK. Платные сервисы не подключались.

Дополнение: кнопка пробок сообщает, что сервис не подключён; маршрут синий, время
подписано как не учитывающее пробки, публичная передача позиции не имитируется.
Проверки: analyze, 73 теста, локализация missing 0 и debug APK — успешно. Проект
Supabase и конфигурация push отсутствуют; реальные чаты не подключены.

Изменён тёмный фильтр карты, на MAPS добавлена текущая скорость GPS с истечением
устаревшего значения; отдельная карта удалена из RIDE, запись поездок сохранена.
Визуальное соответствие референсам и проверка на телефоне остаются в работе.
Пробки и серверное общение не подключены. Проверено: `flutter analyze`, 72 теста,
`flutter build apk --debug`. Debug APK не является новым релизом.
# 25.12.2026 — возобновление оформления

Жалоба пользователя на +12: карта не работает, стекло и цвета не видны, логотип старый.
В +13 заменена иконка Android, свечение вынесено из обрезки, усилен оттенок панелей,
фон применяется к основным страницам. Analyze, 78 тестов, l10n и APK прошли. Причина
проблемы карты не установлена, телефон не подключён; визуальная проверка не выполнена.

Собран APK `0.1.0+12` с локальной конфигурацией: подпись и versionCode проверены,
на телефоне не проверялся. Старые бинарники остаются вне Git; установщик +12 отсутствует.

Найдена предыдущая сессия: подтверждены тёмный фон, стеклянные окна и настройка
свечения. Общие `TileCard` и `SwitchTile` переведены на `GlassPanel`. Analyze,
77 тестов, l10n и debug APK прошли; отдельные элементы и телефон не проверены.

Актуальная копия найдена в `C:\dev\TWIND`. Стеклянная панель применена к
карточкам чатов; остальные экраны остаются в работе. `flutter analyze`, 77 тестов,
проверка локализации и debug APK прошли. На телефоне не проверено. Файлы не удалялись.
