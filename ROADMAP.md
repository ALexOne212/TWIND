# TWIND — ROADMAP и журнал разработки

> Больше, чем дорога.

Это **главный файл входа в проект** для человека или ИИ-агента в новой сессии.
Сначала прочитай [`HANDOFF.md`](HANDOFF.md) (эстафета: что сделано, чего нет, грабли),
затем «Пульс» и «Журнал сессий» здесь → знаешь, где остановились, без перечитывания всего
кода и переписки. Операционные задачи с галочками — в [`CHECKLIST.md`](CHECKLIST.md).
Подробный дневник изменений и проверок — в [`docs/PROGRESS.md`](docs/PROGRESS.md).

## Как пользоваться

- **В начале сессии:** прочитать `HANDOFF.md`, «Пульс» ниже (и раздел «Следующие шаги»),
  открыть `CHECKLIST.md`, при необходимости `docs/ARCHITECTURE.md`. Только потом — код.
- **В конце сессии (обязательно):** обновить «Пульс», дописать запись в «Журнал сессий»
  (по шаблону), отметить статусы в `CHECKLIST.md`; при изменении состояния/планов —
  обновить `HANDOFF.md` и `docs/PROGRESS.md`. Если менялась версия/релиз — обновить
  таблицу «Релизы и артефакты».
- **Правила проекта** (брендинг, локализация, приватность, запрет демо-контента) —
  в [`AGENTS.md`](AGENTS.md). Они важнее любых планов ниже.

---

## Пульс на 24.12.2026

- **Текущая работа:** начата переработка карты и взаимодействия райдеров. В рабочей
  версии изменён тёмный фильтр OSM, на MAPS добавлена скорость по GPS с истечением
  показаний, карта убрана из RIDE (запись и история поездок сохранены). Это ещё не
  полноценное оформление по референсам; проверка на телефоне нужна. Пробки и серверное
  общение не подключены. Debug APK: `build/app/outputs/flutter-apk/app-debug.apk`.
  `flutter analyze` — чисто, `flutter test` — 72 теста, debug APK собран.

### 24.12.2026 · Начало переработки MAPS и RIDE

- Изменён тёмный фильтр подложки, светлая тема сохранена; визуально на телефоне не проверено.
- Скорость MAPS обновляется из GPS, при отсутствии свежих данных скрывается; поток
  останавливается в фоне. RIDE больше не показывает карту, запись поездок сохранена.
- Поиск источника пробок для России начат: у Яндекс Карт есть слой пробок, но условия
  мобильного использования и тариф необходимо уточнить до подключения. Фиктивных данных нет.
- Далее: доработать вид по референсам, проверить темы на устройстве, затем подключать
  общие аккаунты, дружбу, чаты, медиа, приватную геолокацию и push по согласованному плану.

- **Версия:** `0.1.0+9` (`versionCode 9`, `app.rideon.mobile`, БД `rideon.db`).
- **Статус:** карта починена и собрана в `0.1.0+6`: тайлы OpenStreetMap (вместо
  CARTO-заглушки «API KEY REQUIRED») с резервным зеркалом и тёмным стилем, автозапрос
  геолокации при открытии карты с понятными статусами, синяя точка райдера, маршрут по
  дорогам OSRM прямо на карте (сохранение и запуск в `TWIND RIDE`), исправленный
  конструктор маршрутов. В `+8` нижняя панель содержит `HOME`, `MAPS`, `RIDE` и кнопку
  «Меню» для остальных разделов. `flutter analyze` — чисто, `flutter test` — 71 тест,
  `python tools/check_l10n.py` — `keys 1180 literals 1142 missing 0`.
  В `+7` подложка дополнительно приглушена до схематичного вида.
- **Git:** локальный репозиторий (`main`), релиз `0.1.0+6` закоммичен и помечен тегом
  `v0.1.0+6` (предыдущий `v0.1.0+5` — коммит `0adfd92`). Remote ещё не создан.
  Бинарники `releases/*.apk` и `releases/*.exe` в git не входят (`.gitignore`) — они лежат
  в папке `releases/` рядом с `.sha256`.
- **Передача эстафеты:** [`HANDOFF.md`](HANDOFF.md) — единый документ для следующего
  ИИ/разработчика: что сделано в `+6`, чего не сделано, все грабли (CARTO-заглушка,
  OSM/тайлы, синяя точка только после фикса, тесты, OneDrive/Inno Setup, релизный порядок),
  где лежат артефакты и что делать первым. Проверка локализации теперь в репозитории:
  `python tools/check_l10n.py`.
- **Где остановились:** закончен релиз `0.1.0+6` (карта), обновлены `CHECKLIST.md`
  (новые этапы «Карта», «Навигация по меню», «Общение и мессенджер», «Лента новостей»,
  «Уведомления»), `ROADMAP.md`, `HANDOFF.md`, `docs/PROGRESS.md`, `docs/RELEASE_NOTES.md`,
  README и релизные документы.
- **Следующий шаг:** пользователь проверяет карту и меню на телефоне в `0.1.0+9` (`C-10`);
  затем — полный проход навигации (`N-1…N-6`), далее «Общение и мессенджер», «Лента
  новостей», «Уведомления». Новый ИИ начинает с `HANDOFF.md` → `ROADMAP.md` →
  `CHECKLIST.md`.
- **Блокеры:** для P2 нужны проект Supabase и ключи; для стора — собственный keystore;
  для iOS-сборки — macOS runner/сертификат; в среде сборки нет Android-устройства/эмулятора
  (на реальном телефоне проверяет пользователь).

### 24.12.2026 · Релиз `0.1.0+7`: схематичная подложка карты

- **Сделано:** по отзыву пользователя карта оставлена на OSM, но подложка стала тише:
  обновлён `kDarkMapFilter` в `lib/widgets/ride_map.dart` — меньше контраста и цвета,
  единый графитовый тон; добавлена полупрозрачная вуаль только над тайлами. Маршрут,
  маркеры и синяя точка остаются яркими, чтобы карта читалась как схема.
- **Проверено:** `flutter analyze` — No issues found; `flutter test` — 70 тестов,
  все прошли; `test/widget_test.dart` дополнен проверкой нового фильтра и слоя.
  `python tools/check_l10n.py` — `keys 1173 literals 1151 missing 0`.
- **Проверено:** release APK и Windows-установщик собраны; `aapt2` подтвердил
  `versionCode 7`, пакет `app.rideon.mobile`, `TWIND`, `MainActivity`. Тихая установка и
  удаление установщика завершились кодом 0, встроенный APK совпал по SHA-256.
- **Не проверено:** новый вид подложки на реальном телефоне.
- **Где остановились / дальше:** пользователь устанавливает `0.1.0+7` и оценивает карту.
  Если стиль подходит — продолжить аудит навигации (`N-1…N-6`); если нет — настроить
  контраст.

### Следующие шаги (ближайшие 5)

1. `C-10` Пользователь проверяет карту на телефоне: тайлы, разрешение геолокации, синяя
   точка, маршрут по дорогам, «Сохранить» и «В RIDE». При замечаниях — сразу исправить.
2. `N-1…N-2` Этап «Навигация по меню»: пройти все 10 вкладок и 38 маршрутов, единая
   логика кнопки «Назад», убрать «тупики», добавить тесты навигации.
3. `N-3…N-6` Связки с картой, доступность (360×640, SafeArea, ≥44 dp), автотесты.
4. `M-1…M-5` / `F-1…F-4` / `U-1…U-4` — «Общение и мессенджер», «Лента новостей»,
   «Уведомления» (локальная часть до подключения сервера).
5. Параллельно `P1-6…P1-8` (remote, CI, keystore) и `P2-1` (Supabase) — когда будут
   доступы/ключи.

---

## Паспорт проекта

| Параметр | Значение |
| --- | --- |
| Название / слоган | TWIND — «Больше, чем дорога.» / «Дорога начинается здесь.» |
| Платформы | Android (APK, minSdk 24, targetSdk 36); iOS-проект готов, IPA — через macOS/CI |
| Идентификатор | `applicationId`/`namespace`/`AppConfig.appId` = `app.rideon.mobile` (не менять без подтверждения) |
| База данных | SQLite `rideon.db` (sqflite), документы `settings/app`, коллекции `AppState` |
| Стек | Flutter 3.50.3 / Dart 3.14.3, Riverpod 3, GoRouter 18, `flutter_map` 8.4 + `latlong2`, `http`, `crypto`, geolocator, audioplayers, Inno Setup 6.7.3 (установщик Windows) |
| Внешние сервисы | Тайлы OpenStreetMap (`tile.openstreetmap.org` + резерв `tile.openstreetmap.de`), Overpass (3 зеркала), OSRM (`router.project-osrm.org` + резерв `routing.openstreetmap.de/routed-car`), Nominatim — без ключей, запросы с устройства, `User-Agent: TWIND/0.1.0 (app.rideon.mobile)` |
| Серверные сервисы | Supabase, LiveKit, push, облачный ИИ — **не подключены** (честный статус в UI); есть SQL-миграции и edge-черновик |
| Языки | Русский по умолчанию + английский; `tr('...')` в `lib/core/l10n/l10n.dart`, словарь `lib/core/l10n/en_strings.dart` (1180 записей, `tools/check_l10n.py`: `missing 0`) |
| Дизайн | Тёмный деловой UI, плоские поверхности, только векторные иконки, без эмодзи и фото-обложек; токены в `lib/core/theme/` |
| Гоночные принципы | Без демо-контента; без наград за скорость; геолокация приватна (согласие), дом маскируется; TWIND — не экстренная служба |

### Структура и ключевые файлы

```
lib/
  main.dart                  — вход: SQLite-репозиторий + Riverpod
  app.dart                   — MaterialApp.router, тема, KeyedSubtree для смены языка
  core/config/app_config.dart — appVersion, ключи через --dart-define
  core/router/app_router.dart — GoRouter: /onboarding, /auth/login, /auth/register, /feed, ...
  core/l10n/                 — tr(), en_strings.dart
  core/theme/                — цвета, типографика, токены
  data/                      — models.dart, defaults.dart (buildInitialState), repository.dart, storage.dart
  state/                     — app_controller.dart (вся бизнес-логика), places_controller.dart
  features/                  — экраны по доменам (auth, onboarding, feed, map, places, routes, ride, ...)
  widgets/common.dart        — AppPage, InfoBanner, PrimaryButton, FieldLabel, TagPill и др.
  widgets/ride_map.dart      — RideMap (OSM-тайлы, маркеры, линии, камера, атрибуция)
test/                        — logic_test.dart (18), controller_test.dart (32), map_services_test.dart (5), widget_test.dart (16) — всего 71 тест
admin/                       — веб-админка (статические HTML/CSS/JS, mock-E2E)
supabase/                    — migrations/0001_init.sql, 0002_admin.sql, functions/trip-assistant (черновики)
installer/                   — rideon.iss, RideOnPhoneInstall.cs (TWIND — установка на телефон)
tools/                       — build_installer.ps1, generate_assets.py, generate_music.py, check_l10n.py
releases/                    — APK, Windows-установщик, .sha256, README.md (бинарники не в git)
docs/                        — ARCHITECTURE, DESIGN_SYSTEM, PROGRESS, RELEASE_NOTES
```

### Ключевые решения и грабли (не наступать повторно)

- **Форма входа/регистрации** (`lib/features/auth/auth_screen.dart`): всё в одном
  `SingleChildScrollView` внутри `AppPage` (`resizeToAvoidBottomInset: true`), **без**
  нижней панели и **без** ручного `MediaQuery.viewInsets.bottom` — иначе клавиатура
  учитывается дважды и форма схлопывается. Контроллеры/`FocusNode` — в `State`.
- **Локализация:** новые строки — только через `tr(...)` + запись в `en_strings.dart`
  (проверка `python tools\check_l10n.py`; исторический `missing.py` больше не нужен). После
  смены языка снекбары сбрасываются (`KeyedSubtree`) — в тестах их не проверять.
- **Навигация:** только GoRouter (`context.go`/`push`/`pop`); после входа/регистрации —
  `context.go('/feed')`; redirect в `app_router.dart` смотрит на `settings.onboarded`.
- **Модели** `Chat`, `Meeting`, `VoiceRoom` — изменяемые списки по умолчанию (не `const []`).
- **`TagPill`** — `Flexible` + ellipsis; онбординг — `Expanded`/`Align` вместо `Spacer`.
- **`RideMap`** — маркеры с явными размерами 64×64 и `Align`; OSRM-координаты `lng,lat;...`;
  Overpass `nwr[...](around:radius,lat,lng);out center 90;`.
- **Карта (грабли `0.1.0+6`):** CARTO `basemaps.cartocdn.com` отдаёт HTTP 200 с заглушкой
  «API KEY REQUIRED» (~2 КБ) — **не использовать**; тайлы —
  `tile.openstreetmap.org/{z}/{x}/{y}.png`, `fallbackUrl` — `tile.openstreetmap.de`,
  тёмный стиль — `ColorFiltered` только вокруг `TileLayer` (`kDarkMapFilter`), атрибуция
  OSM обязательна. `TileLayer` мутирует `tileProvider.headers` — передавать изменяемую
  map (не `const`). Камера: `focus`/`focusNonce`/`focusZoom`, `fitAll` по `bounds`;
  не перецентрировать на каждое изменение `userPos`. Геолокация — через
  `locationServiceProvider` (в тестах подменяется), маршрутизация — через
  `routingServiceProvider`; без GPS-плагина/сети код обязан мягко деградировать.
  OSM tile usage policy требует валидный `User-Agent` и умеренную нагрузку — при росте
  аудитории нужен свой tile-сервер/офлайн-тайлы (`C-12`, `P2-10`).
- **Тесты:** Ahem-шрифт (каждый символ — квадрат), вьюпорт 430×932 (physical 1290×2796,
  DPR 3.0); в `setUp` — `setL10nLanguage('ru')`; для клавиатуры —
  `tester.view.viewInsets = FakeViewPadding(bottom: 900)` и `resetViewInsets()` в конце.
- **`onboardedState()`** в `widget_test.dart` задаёт `accountEmail`/`passwordHash`/
  `passwordSalt` и `me.name`/`me.username`, т.к. `EditProfileScreen._save` требует имя ≥2
  и никнейм ≥3.

---

## Среда и команды

Инструменты: Flutter `C:\dev\sdk\flutter`, JDK 17 `C:\dev\tools\jdk17\jdk-17.0.21.1+2`,
Android SDK `C:\dev\sdk\android`, Inno Setup `C:\dev\tools\innosetup\ISCC.exe`.
Проект: `C:\Users\Lexon\OneDrive\Desktop\RIDEON` (OneDrive-папка, git-репозиторий).
PowerShell 5 ru-RU; для UTF-8 вывода — `[Console]::OutputEncoding=[System.Text.Encoding]::UTF8`.

```powershell
# Переменные окружения для Flutter/Gradle (в каждом новом shell)
$env:Path="C:\dev\sdk\flutter\bin;C:\dev\tools\jdk17\jdk-17.0.21.1+2\bin;$env:Path"
$env:JAVA_HOME="C:\dev\tools\jdk17\jdk-17.0.21.1+2"
$env:ANDROID_HOME="C:\dev\sdk\android"

# Проверки (ТОЛЬКО из корня проекта — в C:\Users\Lexon\.config\opencode нет pubspec.yaml)
flutter analyze
flutter test

# Release APK (при AccessDenied/OneDrive: остановить gradle и удалить build\app)
& .\android\gradlew.bat --stop
if (Test-Path build\app) { Remove-Item build\app -Recurse -Force }
flutter build apk --release   # → build\app\outputs\flutter-apk\app-release.apk (≈62 МБ)

# Установщик Windows (при ISCC "EndUpdateResource failed (110)": удалить installer\build)
$env:ANDROID_HOME="C:\dev\sdk\android"
powershell -NoProfile -ExecutionPolicy Bypass -File tools\build_installer.ps1
# → releases\TWIND-Setup-0.1.0+N.exe + .sha256

# Проверка словаря локализации (скрипт в репозитории)
$env:PYTHONIOENCODING="utf-8"
python tools\check_l10n.py   # keys 1173 literals 1151 missing 0
```

Проверка APK: `C:\dev\sdk\android\build-tools\36.0.0\aapt2.exe dump badging <apk>` —
`package name='app.rideon.mobile' versionCode='N' versionName='0.1.0'`,
`application-label:'TWIND'`, `launchable-activity: app.rideon.mobile.MainActivity`;
класс `Lapp/rideon/mobile/MainActivity;` в `classes.dex`.

---

## Релизы и артефакты

| Версия | APK | Размер | SHA-256 APK | Установщик | Размер | SHA-256 Setup |
| --- | --- | --- | --- | --- | --- | --- |
| `0.1.0+9` | `releases/twind-v0.1.0+9-release.apk` | 59 107 179 байт (56,4 МБ) | `b90914656e942bda5cdd5ebb5a253bbc9226c378b60896dcf64ec09e7d03cf9c` | `releases/TWIND-Setup-0.1.0+9.exe` | 25 681 594 байт (24,5 МБ) | `fe7cd661edf0cd315842044c6247810f77f9645d69b000a65b479003c8610428` |
| `0.1.0+7` | `releases/twind-v0.1.0+7-release.apk` | 65 184 999 байт (62,2 МБ) | `9c09e2019032300f29214ef1e07135f35b5e2faef861471629794e2683616e43` | `releases/TWIND-Setup-0.1.0+7.exe` | 27 966 268 байт (26,7 МБ) | `bc3dc0b2e989f33dc774a8cf9eb658c675a23a5a50647425c6b649514d99d97b` |
| `0.1.0+6` | `releases/twind-v0.1.0+6-release.apk` | 65 184 999 байт (62,2 МБ) | `655be76958928874595622b3a92dc56cd72e3aaf1c0b72970e278d5a37098b3b` | `releases/TWIND-Setup-0.1.0+6.exe` | 27 966 652 байт (26,7 МБ) | `410370833adcf4286bc715c0e98596002f8f7e287585a30182066cb0a1e49371` |
| `0.1.0+5` (удалён из `releases/` 24.12.2026) | `releases/twind-v0.1.0+5-release.apk` | 65 070 311 байт (62,1 МБ) | `15b46cea8828b1d4484bfc2231a98507e9675fd18b8b7b0efa6f65c253535613` | `releases/TWIND-Setup-0.1.0+5.exe` | 27 924 555 байт (26,6 МБ) | `ecc6f18cbcc7f6f4db3bf99e5a9d5369d2d1733a02bc8df86042abcaf17c3c35` |

- Контрольные суммы продублированы в `releases/*.sha256`. Бинарники исключены из git
  (`.gitignore`: `releases/*.apk`, `releases/*.exe`), контрольные суммы и README — в git.
- Установщик `+7` проверен тихой установкой/удалением: код 0, встроенный `twind.apk`
  совпал по SHA-256 с релизным; внутри установщика — актуальный `releases/README.md`
  (обновлён до сборки установщика).
- История: `+1` — не запускался (неверный пакет `MainActivity`), `+2` — исправлено;
  `+3` — переименование в TWIND, упрощение UI, 10 вкладок; `+4` — удаление демо-контента,
  локализация RU/EN, реальная карта/места/поиск/маршрутизация (59 тестов); `+5` — переделана
  форма входа/регистрации под клавиатуру, 61 тест, подтверждено пользователем на телефоне;
  `+6` — починена карта (тайлы OSM вместо CARTO-заглушки, автогеолокация, маршрут на
  карте, OSRM-резерв), 70 тестов, ждёт проверки пользователем на телефоне.
- Подробности каждого релиза — `docs/RELEASE_NOTES.md`, `docs/PROGRESS.md`.
- Версия `0.1.0+6` прописана в: `pubspec.yaml`, `lib/core/config/app_config.dart`,
  `installer/rideon.iss` (AppBuild 6, VersionInfo 0.1.0.6), `installer/RideOnPhoneInstall.cs`,
  `tools/build_installer.ps1`.

---

## Этапы развития

Детальные задачи и статусы — в [`CHECKLIST.md`](CHECKLIST.md).

### Этап 0 — Среда и фундамент (выполнено, `P0-*`)

Windows 11, Flutter/JDK/Android SDK/Inno Setup установлены, собирается APK.

### Этап 1 — Рабочий продукт MVP (выполнено, `0.1.0+4`…`0.1.0+6`)

Чистый старт без демо-контента, локальный аккаунт, 10 вкладок, лента, реальная карта
(`flutter_map` + OpenStreetMap, в `+6` исправлены тайлы/геолокация/маршрут на карте),
POI Overpass, поиск Nominatim, маршруты OSRM (два сервера), GPS-запись `TWIND RIDE`,
гараж, квесты, клубы/чаты/голосовые комнаты (честный статус LiveKit), музыка, помощь,
уведомления, приватность, помощник поездок, RU/EN, админка и серверный черновик
Supabase, CI-черновики, 70 тестов. Релиз `+6` собран и лежит в `releases/`.
Пользователь подтвердил стабильную работу `+5` на телефоне; `+6` ждёт проверки.

### Приоритетные этапы продукта (после MVP)

По решению пользователя (24.12.2026) продукт развивается по этапам:
**«Карта» → «Навигация по меню» → «Общение и мессенджер» → «Лента новостей» →
«Уведомления»** (детальные пункты `C-*`, `N-*`, `M-*`, `F-*`, `U-*` — в
[`CHECKLIST.md`](CHECKLIST.md)). Этап «Карта» выполнен в `0.1.0+6` (кроме проверки на
телефоне `C-10` и серверного пересечения райдеров `C-11`); текущий фокус — проверка
карты и переход к «Навигации по меню».

### Этап 2 — Серверные сервисы (следующий крупный этап, `P2-*`)

Нужны проект/ключи: Supabase (Auth, синхронизация, Realtime, Storage), модерация на живом
проекте, push FCM/APNs, LiveKit (реальные голосовые комнаты), передача геолокации по
согласию + TTL, серверный ИИ-помощник, собственные/офлайн тайлы.

### Этап 3 — Продукт и рост (`P3-*`)

Совместные поездки с live-трекингом, реальные фото-квесты с камерой, публикация в RuStore /
Google Play / App Store, privacy-first мониторинг, расширение тестов.

### Релизный долг (`P1-*`, можно параллельно с Этапом 2)

Remote-репозиторий и проверка CI, собственный keystore, iOS-сборка на macOS runner,
проверка Android-обвязки в git (`.gitignore` исключает `gradlew`/`gradle-wrapper.jar`).

---

## Журнал сессий

Формат записи (добавлять **сверху**, новые выше старых):

```
### ДД.ММ.ГГГГ · <короткая тема>
- **Сделано:** ...
- **Проверено:** ...
- **Git:** ...
- **Где остановились / дальше:** ...
```

### 24.12.2026 · Релиз `0.1.0+9`: карта и удаление музыки

- **Сделано:** музыка и WAVE удалены из приложения, включая экран, переходы и встроенные
  аудиофайлы. Добавлены светлая/тёмная темы карты и локальный маркер райдера: оранжевая
  стрелка или готовый значок типа мотоцикла. Версия поднята до `0.1.0+9`.
- **Проверено:** `flutter analyze` — чисто; `flutter test` — 71 тест; `python tools/check_l10n.py`
  — `keys 1180 literals 1142 missing 0`; `aapt2` подтвердил `versionCode 9`, пакет
  `app.rideon.mobile`, `TWIND` и `MainActivity`; тихая установка/удаление — код 0,
  встроенный APK совпал по SHA-256.
- **Git:** подготовлены изменения для коммита и тега `v0.1.0+9`; бинарники не входят
  в Git, контрольные суммы и документация входят.
- **Где остановились / дальше:** пользователь устанавливает `+9` и проверяет темы карты,
  маркер, геолокацию и маршрут. В среде сборки устройства нет.

### 24.12.2026 · Передача эстафеты: `HANDOFF.md` и встроенный `tools/check_l10n.py`

- **Сделано:** добавлен [`HANDOFF.md`](HANDOFF.md) — единый документ для следующего
  ИИ/разработчика: порядок входа, паспорт, что сделано в `0.1.0+6` по файлам, честный
  список «чего не сделано» (`C-10`…`C-13`, `N-*`, `M-*`, `F-*`, `U-*`, `P1-*`, `P2-*`),
  правила, технические грабли (CARTO-заглушка, OSM-тайлы и `TileLayer.headers`, камера
  `RideMap`, синяя точка только после реального фикса, OSRM-резерв, тесты, OneDrive/Inno
  Setup, релизный порядок), команды, состояние git/релизов и приоритет следующих шагов.
  Проверка локализации перенесена из временного `$env:TEMP\...\missing.py` в репозиторий:
  `tools/check_l10n.py` (относительные пути, код выхода 1 при пропусках). Ссылки на
  `HANDOFF.md` и новый скрипт добавлены в `AGENTS.md`, `CHECKLIST.md`, `README.md`,
  `ROADMAP.md`; в `docs/ARCHITECTURE.md` исправлено число виджет-тестов (15, а не 27 —
  фактически 18 logic + 32 controller + 5 map_services + 15 widget = 70).
- **Проверено:** `python tools/check_l10n.py` → `keys 1173 literals 1151 missing 0`,
  код выхода 0; число тестов сверено по `test/*.dart` (70); `flutter analyze` и
  `flutter test` не перезапускались, т.к. Dart-код не менялся (последние прогоны после
  фикса синей точки: analyze — чисто, 70 тестов прошли).
- **Git:** отдельный коммит `docs: handoff guide for the next AI and repo-local l10n check`
  (после релизного `639e4f5`).
- **Где остановились / дальше:** релиз `0.1.0+6` готов; пользователь проверяет карту на
  телефоне (`C-10`), затем этап «Навигация по меню» (`N-1…N-6`). Следующий ИИ начинает
  с `HANDOFF.md` → `ROADMAP.md` → `CHECKLIST.md`.

### 24.12.2026 · Релиз 0.1.0+6: починена карта (тайлы, геолокация, маршруты)

- **Причина:** CARTO-тайлы (`basemaps.cartocdn.com`) отдают HTTP 200 с картинкой-заглушкой
  «API KEY REQUIRED» (~2 КБ); карта не запрашивала геолокацию при открытии (только по
  кнопке), открывалась на Москве по умолчанию; на главной карте не было построения
  маршрута; `RideMap` масштабировал зум через `minZoom` и дёргал камеру.
- **Сделано:** `lib/widgets/ride_map.dart` — тайлы `tile.openstreetmap.org` + `fallbackUrl`
  `tile.openstreetmap.de`, тёмный `ColorFilter.matrix` только на `TileLayer`, атрибуция
  «© OpenStreetMap contributors» с `attributionInsets`, `focus`/`focusNonce`/`focusZoom`,
  `fitAll` по `bounds`, без лишних перецентровок; фикс изменяемого `headers`.
  `lib/core/services/location_service.dart` — `locate()` со статусами (`serviceDisabled`,
  `permissionDenied`, `permissionDeniedForever`, `timeout`, `unavailable`), запрос
  разрешения, high→medium→lastKnown (≤30 мин), провайдер `locationServiceProvider`.
  `lib/core/services/routing_service.dart` — резервный сервер
  `routing.openstreetmap.de/routed-car`, таймауты, отбраковка битых ответов, `RouteResult`
  с признаком `onRoads`, `estimate` по прямой, `routingServiceProvider`.
  `lib/features/map/map_screen.dart` — автолокация при открытии, карточка ошибки с
  «Настройки»/«Повторить» и повтором при возврате из настроек, фокус и синяя точка
  только после реального GPS-фикса (на Москве по умолчанию не рисуется),
  планировщик маршрута на карте: «Маршрут» → «Старт от меня» / тап / поиск → OSRM →
  линия, км/мин, бейдж «По дорогам / По прямой», «Повторить по дорогам OSRM»,
  «Сохранить» (`createRoute`), «В RIDE» (`setActiveRoute` → `/ride`), сброс.
  `lib/features/routes/route_create_screen.dart` — автолокация, «Старт от меня» от
  реальной позиции (убран сдвиг), фит карты по точкам/треку, кнопка «Найти меня»,
  синяя точка только после реального фикса.
  `en_strings.dart` — +23 строки (1173 записи, `missing 0`).
- **Проверено:** `flutter analyze` — No issues found; `flutter test` — 70 тестов
  (новые: `test/map_services_test.dart` — 5, 4 виджет-теста карты в `widget_test.dart`);
  `missing.py` — `keys 1173 literals 1151 missing 0`; живые запросы: тайлы OSM 200
  (33 888 / 32 985 байт, image/png), OSRM основной и резервный 200 (`code=Ok`, 337 точек).
  APK `+6` — 65 184 999 байт, SHA-256 `655be769…8b3b` (пересобран после фикса «синяя
  точка только после реального GPS-фикса»), `aapt2`: `versionCode 6`,
  `app.rideon.mobile`, `TWIND`, `MainActivity`, класс в `classes.dex`; установщик `+6` —
  27 966 652 байт, SHA-256 `41037083…9371`; тихая установка/удаление — код 0, встроенный
  `twind.apk` совпал по SHA-256; файлы `+5` удалены.
- **Git:** коммит релиза `+6`, тег `v0.1.0+6`. Remote не создан.
- **Где остановились / дальше:** пользователь проверяет карту на телефоне (`C-10`);
  далее — этап «Навигация по меню» (`N-1…N-6`), затем «Общение и мессенджер», «Лента
  новостей», «Уведомления».

### 24.12.2026 · Git, ROADMAP и CHECKLIST

- **Сделано:** инициализирован git-репозиторий (`main`), добавлен `.gitattributes`;
  создан `CHECKLIST.md` (операционные задачи, статусы, релизный чек-лист); `ROADMAP.md`
  переписан в главный файл входа (пульс, паспорт, среда/команды, релизы, этапы, журнал);
  в `AGENTS.md` добавлено правило читать/обновлять `ROADMAP.md` и `CHECKLIST.md` в начале
  и конце сессии; в `docs/PROGRESS.md` добавлена запись о сессии.
- **Проверено:** пользователь подтвердил стабильную работу `0.1.0+5` на телефоне;
  `flutter analyze` — No issues found (44.4 с); `flutter test` — 61 тест, все прошли;
  `missing.py` — `keys 1150 literals 1130 missing 0`; SHA-256 артефактов совпадают с
  документами; `MainActivity` присутствует в `classes.dex` APK `+5`.
- **Git:** первый коммит текущего состояния (`0.1.0+5` + документы). Бинарники `releases/`
  не коммитятся (`.gitignore`). Remote не создан.
- **Где остановились / дальше:** всё готово к следующему этапу; решить `P3-1` —
  `P1-6…P1-8` (remote/CI/keystore) или `P2-1` (проект Supabase). По умолчанию: P1 → P2.

### 23.12.2026 · Релиз 0.1.0+5: форма входа/регистрации

- **Сделано:** переписана `lib/features/auth/auth_screen.dart` — убран двойной учёт
  клавиатуры (нижняя панель добавляла `viewInsets.bottom` поверх `resizeToAvoidBottomInset`),
  всё содержимое в одной прокручиваемой форме; ошибка в форме + прокрутка к ней; показ/
  скрытие пароля; автозаполнение; live-валидация после первой попытки; добавлены RU/EN
  строки «Показать пароль» / «Скрыть пароль» (словарь 1150); 2 виджет-теста с эмуляцией
  клавиатуры; версия `0.1.0+5`; пересобраны APK (65 070 311 байт, SHA-256 `15b46cea…5613`)
  и установщик (27 924 555 байт, SHA-256 `ecc6f18c…3c35`, после обновления README);
  файлы `+4` удалены; обновлены README/AGENTS/TODO/ROADMAP/docs/releases.
- **Проверено:** `flutter analyze` — чисто; `flutter test` — 61 тест; `aapt2` —
  `versionCode 5`, `app.rideon.mobile`, `TWIND`; тихая установка/удаление установщика.
- **Git:** репозитория ещё не было.
- **Где остановились / дальше:** передать `+5` пользователю для проверки на телефоне.

### 22.12.2026 · Релиз 0.1.0+4: без демо, RU/EN, реальная карта

- **Сделано:** удалён весь демо-контент (`seed.dart`, `isDemo`, демо-заезды/квесты и т.п.);
  `buildInitialState()` — чистое состояние; локализация RU/EN (`tr`, 1148 записей,
  `KeyedSubtree`); `RideMap` на `flutter_map` + OSM/CARTO; `PlacesService` (Overpass,
  3 зеркала), `GeocodingService` (Nominatim), `RoutingService` (OSRM + фолбэк по прямой);
  честные статусы сервисов; исправлены `TagPill`, маркеры карты, модели с `const []`;
  тесты переписаны (59); версия `0.1.0+4`; APK 65 004 779 байт (SHA-256 `bdfa40ee…0eaf`),
  установщик 27 914 896 байт (SHA-256 `9baeb1e9…243c`); старые `+3` удалены.
- **Проверено:** `flutter analyze` — чисто; `flutter test` — 59 тестов; живые запросы
  Nominatim/OSRM/Overpass (200); `aapt2`/`dexdump`; тихая установка/удаление установщика.
- **Git:** репозитория ещё не было.
- **Где остановились / дальше:** пользователь сообщил о баге формы входа на телефоне.

### Ранее (до 22.12.2026)

- `0.1.0+1` — первая сборка; не запускалась на Android (неверный пакет `MainActivity`).
- `0.1.0+2` — исправлен пакет `MainActivity` → `app.rideon.mobile`.
- `0.1.0+3` — переименование в TWIND, упрощение UI (плоские поверхности, векторные иконки),
  10 основных вкладок, исправления регистрации и загрузки карты.
- Этап 0–1: среда, дизайн-система, SQLite-слой, 38 маршрутов GoRouter, все основные
  экраны, серверный черновик Supabase, веб-админка `admin/` (mock-E2E 21 проверка),
  CI-черновики, документация. Подробнее — `docs/PROGRESS.md`.

---

## Риски и технический долг

- **Нет remote/CI-прогона:** `.github/workflows` есть, но на живом GitHub не запускались.
  `.gitignore` исключает `android/gradlew`, `android/gradlew.bat`, `gradle-wrapper.jar` —
  проверить, что CI-сборка Android от этого не падает (`P1-10`).
- **Подпись:** release APK подписан отладочным ключом; для стора нужен свой keystore (`P1-8`).
- **iOS:** сборка возможна только на macOS + Xcode; локально на Windows не проверялась.
- **Нет устройства в среде разработки:** проверка UI на реальном Android — через
  пользователя; тесты используют вьюпорт 430×932 и эмуляцию клавиатуры.
- **Публичные сервисы:** Overpass/OSRM/Nominatim имеют лимиты и могут быть недоступны
  (`overpass-api.de` — 502, `maps.mail.ru` — таймаут, `routing.openstreetmap.de` иногда
  отвечает дольше 8 с); UI показывает ошибку/повтор или маршрут «по прямой».
- **Тайлы OpenStreetMap:** `tile.openstreetmap.org` — бесплатный публичный сервер по
  OSM Tile Usage Policy (нужен валидный `User-Agent`, умеренная нагрузка, без массовой
  загрузки); CARTO-тайлы больше не используются — отдают заглушку «API KEY REQUIRED».
  Для роста аудитории нужен свой tile-сервер/офлайн-тайлы (`C-12`, `P2-10`).
- **Серверные сервисы не подключены:** Supabase, LiveKit, push, облачный ИИ — UI честно
  пишет «не подключено»; админка проверена только на mock-Supabase.
- **OneDrive-папка:** сборка APK может падать на удалении `build\app` (лечится
  `gradlew --stop` + удаление `build\app`); ISCC иногда падает с `EndUpdateResource failed
  (110)` (лечится удалением `installer\build`).
- **Камера/галерея** не подключены — используются встроенные векторные метки-обложки.
- **Голосовые комнаты** не передают звук; геолокация не передаётся другим райдерам —
  это явно указано в UI.

---

## Документы

- [`HANDOFF.md`](HANDOFF.md) — передача эстафеты: сделано/не сделано, нюансы, следующие шаги.
- [`HANDOFF_PROMPT.md`](HANDOFF_PROMPT.md) — готовый промт для вставки в новую сессию ИИ.
- [`CHECKLIST.md`](CHECKLIST.md) — рабочий чек-лист и статусы задач (обновлять каждую сессию).
- [`AGENTS.md`](AGENTS.md) — правила проекта для людей и ИИ-агентов.
- [`TODO.md`](TODO.md) — исторический чек-лист выполнения (по релизам).
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — архитектура, данные, серверный черновик.
- [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md) — цвета, шрифты, компоненты.
- [`docs/PROGRESS.md`](docs/PROGRESS.md) — подробный дневник изменений и проверок.
- [`docs/RELEASE_NOTES.md`](docs/RELEASE_NOTES.md) — заметки к релизу `0.1.0+6`.
- [`releases/README.md`](releases/README.md) — артефакты, контрольные суммы, установка.
- [`installer/README.md`](installer/README.md) — Windows-установщик: как работает и как собрать.
- [`admin/README.md`](admin/README.md) — веб-админка: подключение Supabase, роли, проверки.
- [`supabase/README.md`](supabase/README.md) — серверная часть (черновик).
