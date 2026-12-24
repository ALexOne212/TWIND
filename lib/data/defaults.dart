import '../core/utils/format.dart';
import '../core/utils/geo.dart';
import 'models.dart';

import '../core/l10n/l10n.dart';
/// Clean starting state for a fresh installation: one local rider (the device
/// owner) and the product's quest/achievement catalogue. No sample riders,
/// posts, places, trips or other fabricated content is created.
AppState buildInitialState() {
  final me = Rider(
    id: 'me',
    name: '',
    username: '',
    hue: 210,
    pos: kCityCenter,
    coverAsset: photoAsset(5),
    isMe: true,
  );

  final quests = <Quest>[
    Quest(
      id: 'q_daily_km',
      title: tr('40 километров за день'),
      description:
          tr('Без гонки за скоростью — важен сам путь. Прогресс растёт по поездкам, записанным в TWIND RIDE.'),
      type: 'daily',
      xp: 40,
      progress: 0,
      target: 40,
      iconKey: 'road',
    ),
    Quest(
      id: 'q_daily_help',
      title: tr('Откликнись на просьбу о помощи'),
      description:
          tr('Загляните в раздел «Помощь» и отзовитесь тому, кто рядом. Даже совет в чате имеет значение.'),
      type: 'daily',
      xp: 50,
      progress: 0,
      target: 1,
      iconKey: 'hand',
    ),
    Quest(
      id: 'q_team_club',
      title: tr('Командный заезд: 500 км'),
      description:
          tr('Суммарный пробег участников за неделю. Внеси свои километры — просто выезжай на дорогу.'),
      type: 'team',
      xp: 120,
      progress: 0,
      target: 500,
      iconKey: 'team',
    ),
    Quest(
      id: 'q_team_help',
      title: tr('Помощь двоим райдерам'),
      description: tr('Ответьте на две просьбы о помощи в разделе «Помощь».'),
      type: 'team',
      xp: 90,
      progress: 0,
      target: 2,
      iconKey: 'hand',
    ),
  ];

  final achievements = <Achievement>[
    Achievement(
      id: 'a_start',
      title: tr('Старт дан'),
      description: tr('Открыть TWIND и заглянуть в ленту'),
      iconKey: 'spark',
      target: 1,
      progress: 1,
      xp: 0,
    ),
    Achievement(
      id: 'a_garage',
      title: tr('Гараж настроен'),
      description: tr('Добавить свой мотоцикл в виртуальный гараж'),
      iconKey: 'wrench',
      target: 1,
      xp: 20,
    ),
    Achievement(
      id: 'a_first_trip',
      title: tr('Первый выезд'),
      description: tr('Записать первую поездку в TWIND RIDE'),
      iconKey: 'flag',
      target: 1,
      xp: 20,
    ),
    Achievement(
      id: 'a_ten_trips',
      title: tr('Десять выездов'),
      description: tr('Десять записанных поездок'),
      iconKey: 'road',
      target: 10,
      xp: 60,
    ),
    Achievement(
      id: 'a_100km',
      title: tr('Сотня'),
      description: tr('100 км в записанных поездках'),
      iconKey: 'route',
      target: 100,
      xp: 40,
    ),
    Achievement(
      id: 'a_500km',
      title: tr('Полтысячи'),
      description: tr('500 км в записанных поездках'),
      iconKey: 'mountain',
      target: 500,
      xp: 100,
    ),
    Achievement(
      id: 'a_route',
      title: tr('Автор маршрута'),
      description: tr('Создать собственный маршрут'),
      iconKey: 'map',
      target: 1,
      xp: 30,
    ),
    Achievement(
      id: 'a_helper',
      title: tr('Свои в беде не бросают'),
      description: tr('Откликнуться на просьбу о помощи'),
      iconKey: 'hand',
      target: 1,
      xp: 30,
    ),
    Achievement(
      id: 'a_club',
      title: tr('В клубе'),
      description: tr('Вступить в мотоклуб или сообщество'),
      iconKey: 'team',
      target: 1,
      xp: 20,
    ),
    Achievement(
      id: 'a_storyteller',
      title: tr('Рассказчик'),
      description: tr('Опубликовать три записи в ленте'),
      iconKey: 'pen',
      target: 3,
      xp: 40,
    ),
  ];

  return AppState(
    settings: Settings(),
    riders: [me],
    posts: [],
    comments: [],
    routes: [],
    places: [],
    trips: [],
    clubs: [],
    chats: [],
    rooms: [],
    quests: quests,
    achievements: achievements,
    bikes: [],
    maintenance: [],
    helpRequests: [],
    meets: [],
    notifications: [],
    reports: [],
  );
}
