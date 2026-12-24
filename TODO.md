# TWIND — TODO

## Среда
- [x] Проверить ОС, Flutter, Dart, JDK, Android SDK.
- [x] Установить Flutter 3.50.3 (`C:\dev\sdk\flutter`), OpenJDK 17 (`C:\dev\tools\jdk17`), Android SDK (`C:\dev\sdk\android`).
- [x] Принять лицензии, установить platform-tools, platforms android-35/36, build-tools 36.0.0, NDK r28c.
- [x] Настроить `JAVA_HOME`, `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `PATH`.
- [x] Android toolchain подтверждён сборкой APK.
- [x] Inno Setup 6.7.3 установлен в `C:\dev\tools\innosetup` (`winget install --id JRSoftware.InnoSetup`).

## Проект
- [x] Структура каталогов, `AGENTS.md`, `ROADMAP.md`, `TODO.md`.
- [x] Ассеты: 12 обложек-исходников, иконка, сплэш, 3 трека, шрифты (`tools/`), логотип TWIND.
- [x] `flutter create` (android, ios), `pubspec.yaml`, шрифты, иконки, splash.
- [x] Дизайн-система (цвета, тема, типографика, плоские поверхности).
- [x] Локализация ru/en: `tr(...)` + `lib/core/l10n/en_strings.dart` (1180 записей, покрытие 100%, русский по умолчанию, переключение без перезапуска).
- [x] Модели данных и SQLite-хранилище (`docs`-коллекции, `rideon.db`).
- [x] Репозиторий (Riverpod `Notifier`) и чистое стартовое состояние `buildInitialState()` без демо-данных.
- [x] Роутер GoRouter: `ShellRoute` с 10 вкладками (38 маршрутов), вторичные маршруты вне shell.
- [x] Онбординг и локальная авторизация/регистрация (без демо-входа); исправлен баг «отката» при регистрации (`context.go`); в `0.1.0+5` переделана форма входа/регистрации под открытую клавиатуру.
- [x] Лента, пост, комментарии, композер, «Кто катает?».
- [x] Карта: `flutter_map` 8.4, тайлы OpenStreetMap (`tile.openstreetmap.org` + резерв `tile.openstreetmap.de`; в `+6` заменены CARTO-заглушки), тёмный стиль, автогеолокация при открытии с понятными статусами, синяя точка, построение маршрута по дорогам OSRM прямо на карте, реальные POI (Overpass), поиск Nominatim, слои, согласие на геолокацию, атрибуция.
- [x] TWIND RIDE: реальная GPS-запись (geolocator), сохранение поездки; демо-заезды удалены.
- [x] Маршруты: список, детали, конструктор, «Удиви меня»; дорожная геометрия OSRM + фолбэк по прямой.
- [x] Места: реальные POI из OpenStreetMap (8 категорий, 3 зеркала Overpass, кэш 10 минут), без выдуманных рейтингов, загрузка/ошибка/повтор.
- [x] Гараж и обслуживание.
- [x] Квесты, достижения, уровни (без наград за скорость); фото-квесты с проверкой остановки и геозоны.
- [x] Статистика и детали поездки.
- [x] Клубы, чаты, голосовые комнаты (честный статус LiveKit).
- [x] Музыкальный плеер (3 локальных трека).
- [x] Помощь, жалобы/модерация, уведомления, приватность, настройки.
- [x] Помощник планирования поездок на устройстве (реальные POI + OSRM по дням).
- [x] Устранены переполнения на узких экранах (клубы, уведомления, композер, онбординг, маркеры карты).
- [x] Брендинг TWIND: переименование видимых строк и подписей платформ, векторный логотип.
- [x] Упрощение интерфейса: убраны крупные фото/стекломорфизм, `CoverImage` — векторный паттерн, `PostCard` и профиль без крупных блоков-обложек.
- [x] 10 основных экранов с плавным переключением: `TWIND HOME/MAPS/RIDE/QUEST/VOICE/GARAGE/CREW/CLUBS/WAVE/PROFILE`; док 5×2 и боковой рейл.
- [x] Удалён весь демо-контент и демо-режим (`seed.dart`, `isDemo`, `DemoBadge`, демо-заезд, демо-квест, «Демо-дом»); старт — пустое локальное состояние.

## Серверная часть (черновик, не применён)
- [x] `supabase/migrations/0001_init.sql`: PostGIS, таблицы, RLS, XP-леджер, RPC.
- [x] `supabase/migrations/0002_admin.sql`: сотрудники, аудит, RPC `admin_*`.
- [x] `supabase/functions/trip-assistant/index.ts` — черновик edge-функции без секретов.
- [x] `supabase/config.toml`, `supabase/README.md`, `env/example.json`.
- [x] GitHub Actions: `android.yml` (analyze/test/APK), `ios.yml` (macOS, no-codesign).

## Проверка и релиз (`0.1.0+9`)
- [x] Причина нерабочей карты найдена: CARTO-тайлы отдают HTTP 200 с заглушкой «API KEY REQUIRED» (~2 КБ); заменены на бесплатные тайлы OpenStreetMap + резервное зеркало, тёмный фильтр только на слой тайлов, атрибуция OSM.
- [x] Геолокация: `LocationService.locate()` со статусами и fallback high→medium→lastKnown, запрос разрешения, карточка ошибки с «Настройки»/«Повторить», повтор при возврате из настроек; автолокация при открытии карты и конструктора маршрута.
- [x] Маршрут на карте: «Маршрут» → «Старт от меня» / тап / поиск → OSRM (основной + резерв `routing.openstreetmap.de`) → линия, км/мин, «Сохранить», «В RIDE», сброс; при недоступности OSRM — схема по прямой.
- [x] `RideMap`: явные `focus`/`focusNonce`/`focusZoom`, корректный `minZoom`, `fitAll` по `bounds`, без лишних перецентровок; исправлен `const`-`headers` для `TileLayer`.
- [x] Новые строки RU/EN (`en_strings.dart` — 1180 записей, `check_l10n.py`: `keys 1180 literals 1142 missing 0`).
- [x] Музыка удалена полностью: экран WAVE, маршруты, клубные/профильные переходы и три
  встроенных аудиофайла.
- [x] Карта получила светлую/тёмную тему и локальный выбор маркера райдера.
- [x] Тесты: +9 (`map_services_test.dart` — 5, виджет-тесты карты — 4); `flutter test` — 71 тест, все прошли; `flutter analyze` — No issues found.
- [x] Живые запросы: тайлы OSM 200 (33 888 / 32 985 байт, image/png), OSRM основной и резервный 200 (`code=Ok`, 337 точек).
- [x] `flutter build apk --release` — 59 107 179 байт (56,4 МБ), `releases/twind-v0.1.0+9-release.apk`, SHA-256 `b90914656e942bda5cdd5ebb5a253bbc9226c378b60896dcf64ec09e7d03cf9c`; `aapt2`: `versionCode 9`, `versionName 0.1.0`, `app.rideon.mobile`, label `TWIND`, `MainActivity`.
- [x] Установщик Windows: `releases/TWIND-Setup-0.1.0+9.exe` — 25 681 594 байт (24,5 МБ), SHA-256 `fe7cd661edf0cd315842044c6247810f77f9645d69b000a65b479003c8610428`; тихая установка/удаление — код 0, встроенный `twind.apk` совпал по SHA-256; встроенный `README.md` актуален.
- [x] Старые файлы `+6/+7` удалены из `releases/`; версии и документы обновлены; коммит и тег `v0.1.0+9`.
- [ ] Проверка карты `0.1.0+9` на реальном Android-устройстве (пользователь): темы, маркер, тайлы, разрешение геолокации, синяя точка, маршрут, «Сохранить», «В RIDE».

## Визуальная доработка карты
- [~] Приглушить OSM-подложку до спокойного схематичного вида, сохранив яркими маршрут,
  маркеры и синюю точку; проверить на телефоне после сборки.

## Проверка и релиз (`0.1.0+5`)
- [x] Форма входа/регистрации переделана (`lib/features/auth/auth_screen.dart`): убран двойной учёт клавиатуры, поля/кнопка/ошибка в одной прокручиваемой форме, сохранение ввода, показ/скрытие пароля, автозаполнение, live-валидация после первой попытки, прокрутка к ошибке.
- [x] Строки «Показать пароль» / «Скрыть пароль» добавлены в RU/EN (`en_strings.dart` — 1150 записей, `missing.py`: `missing 0`).
- [x] Добавлены 2 виджет-теста с эмуляцией открытой клавиатуры (регистрация и ошибка входа); `flutter test` — 61 тест, все прошли.
- [x] `flutter analyze` — No issues found!
- [x] `flutter build apk --release` — 65 070 311 байт (62,1 МБ), `releases/twind-v0.1.0+5-release.apk`, SHA-256 `15b46cea8828b1d4484bfc2231a98507e9675fd18b8b7b0efa6f65c253535613`; `aapt2`: `versionCode 5`, `versionName 0.1.0`, `app.rideon.mobile`, label `TWIND`, `launchable-activity app.rideon.mobile.MainActivity`.
- [x] Установщик Windows: `releases/TWIND-Setup-0.1.0+5.exe` — 27 924 555 байт (26,6 МБ), SHA-256 `ecc6f18cbcc7f6f4db3bf99e5a9d5369d2d1733a02bc8df86042abcaf17c3c35`; тихая установка/удаление проверены, установленный `twind.apk` совпал по SHA-256 с релизным; встроенные `README.md` актуальны.
- [x] Старые файлы `+4` удалены из `releases/`; документы/версии обновлены.
- [x] Проверка запуска `0.1.0+5` и формы входа/регистрации с клавиатурой на реальном Android-устройстве: пользователь подтвердил стабильную работу (24.12.2026).

## Проверка и релиз (`0.1.0+4`)
- [x] `flutter analyze` — No issues found.
- [x] `flutter test` — 59 тестов, все прошли (logic, controller, widget; проверка локализации RU/EN).
- [x] Живые запросы сервисов проверены из среды разработки: Nominatim (200), OSRM (200), Overpass `overpass.openstreetmap.fr` (200); `overpass-api.de` (502) и `maps.mail.ru` (таймаут) — запасные зеркала.
- [x] `flutter build apk --release` — 65 004 779 байт (62,0 МБ), `releases/twind-v0.1.0+4-release.apk`, SHA-256 `bdfa40ee95f563ea991749525d6f751b0d1d2f5094596c6edb535db739300eaf`.
- [x] Проверено по APK: `versionCode 4`, `versionName 0.1.0`, `package app.rideon.mobile`, `application-label 'TWIND'`, `launchable-activity: app.rideon.mobile.MainActivity`, класс `Lapp/rideon/mobile/MainActivity;` в `classes.dex`. На реальном телефоне — **не проверялось** (нет устройства/эмулятора).
- [x] Установщик Windows: `releases/TWIND-Setup-0.1.0+4.exe` — 27 914 896 байт (26,6 МБ), SHA-256 `9baeb1e944f903c86cd9251422058335e9a3f944161e653b2b44ac71e426243c`; внутри `twind.apk`; тихая установка/удаление проверены, установленный APK совпал по SHA-256 с релизным; установка на живой телефон по USB не проверялась.
- [x] Старые файлы `+3` удалены из `releases/`; `docs/PROGRESS.md`, `docs/RELEASE_NOTES.md`, `releases/README.md`, `installer/README.md`, `README.md`, `AGENTS.md` — актуальные версии/размеры/хеши.
- [ ] Проверка запуска `0.1.0+4` на реальном Android-устройстве (нужен телефон или эмулятор с аппаратной виртуализацией).
- [ ] iOS: `flutter build ios --no-codesign` в CI на macOS (локально на Windows невозможно).

## Этап 2 (после появления проекта Supabase)
- [ ] Создать бесплатный проект Supabase и применить `0001_init.sql`, затем `0002_admin.sql`.
- [ ] Выдать себе роль `admin` в `admin_users`, открыть `admin/` и войти (см. `admin/README.md`).
- [ ] Подключить `supabase_flutter`, Auth, синхронизацию, Realtime, Storage.
- [ ] LiveKit: токены через edge-функцию, реальные голосовые комнаты.
- [ ] Push FCM/APNs, очередь модерации, камера/галерея.
- [ ] Серверный ИИ-помощник (edge-функция с LLM) поверх локального планировщика.
- [ ] Собственный keystore для подписи release APK/AAB.
