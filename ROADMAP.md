# TWIND — ROADMAP и журнал разработки

> Больше, чем дорога.

Это **главный файл входа в проект** для человека или ИИ-агента в новой сессии.
Прочитал «Пульс» и «Журнал сессий» → знаешь, где остановились, без перечитывания всего
кода и переписки. Операционные задачи с галочками — в [`CHECKLIST.md`](CHECKLIST.md).
Подробный дневник изменений и проверок — в [`docs/PROGRESS.md`](docs/PROGRESS.md).

## Как пользоваться

- **В начале сессии:** прочитать «Пульс» ниже (и раздел «Следующие шаги»), открыть
  `CHECKLIST.md`, при необходимости `docs/ARCHITECTURE.md`. Только потом — код.
- **В конце сессии (обязательно):** обновить «Пульс», дописать запись в «Журнал сессий»
  (по шаблону), отметить статусы в `CHECKLIST.md`. Если менялась версия/релиз — обновить
  таблицу «Релизы и артефакты» и `docs/PROGRESS.md`.
- **Правила проекта** (брендинг, локализация, приватность, запрет демо-контента) —
  в [`AGENTS.md`](AGENTS.md). Они важнее любых планов ниже.

---

## Пульс на 24.12.2026

- **Версия:** `0.1.0+5` (`versionCode 5`, `app.rideon.mobile`, БД `rideon.db`).
- **Статус:** стабильно; пользователь подтвердил на своём телефоне (24.12.2026):
  «приложение стабильное, все функции работают». Регрессий после переделки формы
  входа/регистрации не выявлено.
- **Git:** репозиторий инициализирован (`git init`, ветка `main`), первый коммит —
  `0.1.0+5` + `ROADMAP.md` + `CHECKLIST.md`, помечен тегом `v0.1.0+5`. Remote ещё не
  создан (локальный репозиторий, 212 файлов, `.git` ≈ 9,7 МБ).
  Бинарники `releases/*.apk` и `releases/*.exe` в git не входят (`.gitignore`) — они лежат
  в папке `releases/` рядом с `.sha256`.
- **Где остановились:** закончен релиз `0.1.0+5` (форма входа/регистрации под клавиатуру),
  зафиксирован git, заведены `ROADMAP.md` (этот файл) и `CHECKLIST.md`.
- **Следующий шаг:** `P3-1` — согласовать приоритет: `P1-6…P1-8` (remote + CI + свой
  keystore) или сразу `P2-1` (создать проект Supabase и применить миграции). По умолчанию
  идём по порядку: **P1 → P2 → P3**.
- **Блокеры:** для P2 нужны проект Supabase и ключи; для стора — собственный keystore;
  для iOS-сборки — macOS runner/сертификат; в среде сборки нет Android-устройства/эмулятора
  (на реальном телефоне проверяет пользователь).

### Следующие шаги (ближайшие 5)

1. `P1-6` Создать remote (GitHub/GitLab) и запушить `main`; заодно проверить `.gitignore`
   Android-обвязки (`gradlew`/`gradle-wrapper.jar` сейчас исключены — см. `P1-10`).
2. `P1-7` Прогнать GitHub Actions (`android.yml`, `ios.yml`) на реальном remote.
3. `P1-8` Свой keystore и подписанный release APK/AAB.
4. `P2-1` Проект Supabase + миграции `0001_init.sql`, `0002_admin.sql`.
5. `P2-2` Подключить `supabase_flutter` (Auth), затем `P2-3` синхронизация.

---

## Паспорт проекта

| Параметр | Значение |
| --- | --- |
| Название / слоган | TWIND — «Больше, чем дорога.» / «Дорога начинается здесь.» |
| Платформы | Android (APK, minSdk 24, targetSdk 36); iOS-проект готов, IPA — через macOS/CI |
| Идентификатор | `applicationId`/`namespace`/`AppConfig.appId` = `app.rideon.mobile` (не менять без подтверждения) |
| База данных | SQLite `rideon.db` (sqflite), документы `settings/app`, коллекции `AppState` |
| Стек | Flutter 3.50.3 / Dart 3.14.3, Riverpod 3, GoRouter 18, `flutter_map` 8.4 + `latlong2`, `http`, `crypto`, geolocator, audioplayers, Inno Setup 6.7.3 (установщик Windows) |
| Внешние сервисы | OSM/CARTO тайлы, Overpass (3 зеркала), OSRM, Nominatim — без ключей, запросы с устройства, `User-Agent: TWIND/0.1.0 (app.rideon.mobile)` |
| Серверные сервисы | Supabase, LiveKit, push, облачный ИИ — **не подключены** (честный статус в UI); есть SQL-миграции и edge-черновик |
| Языки | Русский по умолчанию + английский; `tr('...')` в `lib/core/l10n/l10n.dart`, словарь `lib/core/l10n/en_strings.dart` (1150 записей, `missing.py`: `missing 0`) |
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
  widgets/common.dart        — AppPage, InfoBanner, PrimaryButton, FieldLabel, TagPill, RideMap и др.
test/                        — logic_test.dart, controller_test.dart, widget_test.dart (всего 61 тест)
admin/                       — веб-админка (статические HTML/CSS/JS, mock-E2E)
supabase/                    — migrations/0001_init.sql, 0002_admin.sql, functions/trip-assistant (черновики)
installer/                   — rideon.iss, RideOnPhoneInstall.cs (TWIND — установка на телефон)
tools/                       — build_installer.ps1, generate_assets.py, generate_music.py
releases/                    — APK, Windows-установщик, .sha256, README.md (бинарники не в git)
docs/                        — ARCHITECTURE, DESIGN_SYSTEM, PROGRESS, RELEASE_NOTES
```

### Ключевые решения и грабли (не наступать повторно)

- **Форма входа/регистрации** (`lib/features/auth/auth_screen.dart`): всё в одном
  `SingleChildScrollView` внутри `AppPage` (`resizeToAvoidBottomInset: true`), **без**
  нижней панели и **без** ручного `MediaQuery.viewInsets.bottom` — иначе клавиатура
  учитывается дважды и форма схлопывается. Контроллеры/`FocusNode` — в `State`.
- **Локализация:** новые строки — только через `tr(...)` + запись в `en_strings.dart`
  (проверка `missing.py`, `$env:TEMP\opencode\twind_tools\missing.py`). После смены языка
  снекбары сбрасываются (`KeyedSubtree`) — в тестах их не проверять.
- **Навигация:** только GoRouter (`context.go`/`push`/`pop`); после входа/регистрации —
  `context.go('/feed')`; redirect в `app_router.dart` смотрит на `settings.onboarded`.
- **Модели** `Chat`, `Meeting`, `VoiceRoom` — изменяемые списки по умолчанию (не `const []`).
- **`TagPill`** — `Flexible` + ellipsis; онбординг — `Expanded`/`Align` вместо `Spacer`.
- **`RideMap`** — маркеры с явными размерами 64×64 и `Align`; OSRM-координаты `lng,lat;...`;
  Overpass `nwr[...](around:radius,lat,lng);out center 90;`.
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

# Проверка словаря локализации
$env:PYTHONIOENCODING="utf-8"
python "$env:TEMP\opencode\twind_tools\missing.py"   # keys 1150 literals 1130 missing 0
```

Проверка APK: `C:\dev\sdk\android\build-tools\36.0.0\aapt2.exe dump badging <apk>` —
`package name='app.rideon.mobile' versionCode='N' versionName='0.1.0'`,
`application-label:'TWIND'`, `launchable-activity: app.rideon.mobile.MainActivity`;
класс `Lapp/rideon/mobile/MainActivity;` в `classes.dex`.

---

## Релизы и артефакты

| Версия | APK | Размер | SHA-256 APK | Установщик | Размер | SHA-256 Setup |
| --- | --- | --- | --- | --- | --- | --- |
| `0.1.0+5` | `releases/twind-v0.1.0+5-release.apk` | 65 070 311 байт (62,1 МБ) | `15b46cea8828b1d4484bfc2231a98507e9675fd18b8b7b0efa6f65c253535613` | `releases/TWIND-Setup-0.1.0+5.exe` | 27 924 555 байт (26,6 МБ) | `ecc6f18cbcc7f6f4db3bf99e5a9d5369d2d1733a02bc8df86042abcaf17c3c35` |

- Контрольные суммы продублированы в `releases/*.sha256`. Бинарники исключены из git
  (`.gitignore`: `releases/*.apk`, `releases/*.exe`), контрольные суммы и README — в git.
- Установщик `+5` проверен тихой установкой/удалением: код 0, встроенный `twind.apk`
  совпал по SHA-256 с релизным. Внутри установщика — актуальные `README.md` и
  `installer/README.md` (пересобран после обновления README).
- История: `+1` — не запускался (неверный пакет `MainActivity`), `+2` — исправлено;
  `+3` — переименование в TWIND, упрощение UI, 10 вкладок; `+4` — удаление демо-контента,
  локализация RU/EN, реальная карта/места/поиск/маршрутизация (59 тестов); `+5` — переделана
  форма входа/регистрации под клавиатуру, 61 тест, подтверждено пользователем на телефоне.
- Подробности каждого релиза — `docs/RELEASE_NOTES.md`, `docs/PROGRESS.md`.
- Версия `0.1.0+5` прописана в: `pubspec.yaml`, `lib/core/config/app_config.dart`,
  `installer/rideon.iss` (AppBuild 5, VersionInfo 0.1.0.5), `installer/RideOnPhoneInstall.cs`,
  `tools/build_installer.ps1`.

---

## Этапы развития

Детальные задачи и статусы — в [`CHECKLIST.md`](CHECKLIST.md).

### Этап 0 — Среда и фундамент (выполнено, `P0-*`)

Windows 11, Flutter/JDK/Android SDK/Inno Setup установлены, собирается APK.

### Этап 1 — Рабочий продукт MVP (выполнено, `0.1.0+4` и `0.1.0+5`)

Чистый старт без демо-контента, локальный аккаунт, 10 вкладок, лента, реальная карта
(`flutter_map` + OSM/CARTO), POI Overpass, поиск Nominatim, маршруты OSRM, GPS-запись
`TWIND RIDE`, гараж, квесты, клубы/чаты/голосовые комнаты (честный статус LiveKit),
музыка, помощь, уведомления, приватность, помощник поездок, RU/EN, админка и серверный
черновик Supabase, CI-черновики, 61 тест. Релизы `+4` и `+5` собраны и лежат в `releases/`.
Пользователь подтвердил стабильную работу `+5` на телефоне.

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
  (`overpass-api.de` — 502, `maps.mail.ru` — таймаут); UI показывает ошибку/повтор или
  маршрут «по прямой».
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

- [`CHECKLIST.md`](CHECKLIST.md) — рабочий чек-лист и статусы задач (обновлять каждую сессию).
- [`AGENTS.md`](AGENTS.md) — правила проекта для людей и ИИ-агентов.
- [`TODO.md`](TODO.md) — исторический чек-лист выполнения (по релизам).
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — архитектура, данные, серверный черновик.
- [`docs/DESIGN_SYSTEM.md`](docs/DESIGN_SYSTEM.md) — цвета, шрифты, компоненты.
- [`docs/PROGRESS.md`](docs/PROGRESS.md) — подробный дневник изменений и проверок.
- [`docs/RELEASE_NOTES.md`](docs/RELEASE_NOTES.md) — заметки к релизу `0.1.0+5`.
- [`releases/README.md`](releases/README.md) — артефакты, контрольные суммы, установка.
- [`installer/README.md`](installer/README.md) — Windows-установщик: как работает и как собрать.
- [`admin/README.md`](admin/README.md) — веб-админка: подключение Supabase, роли, проверки.
- [`supabase/README.md`](supabase/README.md) — серверная часть (черновик).
