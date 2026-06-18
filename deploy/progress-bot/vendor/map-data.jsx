// map-data.jsx — данные карты экранов: персоны, пути, инвентарь, пробелы.
// Статусы: 'done' — есть макет · 'part' — частично · 'none' — макета нет.

const M_PERSONAS = [
  { id: 'guest',     name: 'Гость',            color: '#7d97f6', desc: 'не зарегистрирован, смотрит и решает' },
  { id: 'player',    name: 'Игрок',            color: '#e3b172', desc: 'играет партии на деньги' },
  { id: 'puzzler',   name: 'Решатель пазлов',  color: '#56cc93', desc: 'решает пазлы на ставку' },
  { id: 'bettor',    name: 'Зритель',           color: '#f0708a', desc: 'смотрит live-партии в прямом эфире' },
  { id: 'organizer', name: 'Организатор',      color: '#b78df0', desc: 'создаёт и ведёт турниры' },
  { id: 'sponsor',   name: 'Спонсор / бренд',  color: '#5ec9e8', desc: 'покупает размещения и турниры' },
  { id: 'moderator', name: 'Модератор',        color: '#c7cfe8', desc: 'трибунал и fair-play' },
];

// ---- Инвентарь экранов, по зонам продукта --------------------------------
const M_AREAS = [
  {
    id: 'access', title: 'Вход и онбординг',
    screens: [
      {
        id: 'landing', title: 'Промо-лендинг', file: 'Landing.html', dev: '💻📱',
        preview: { src: 'Landing.html', w: 1440, h: 1200 },
        inter: 'Знакомится с продуктом до регистрации: как идут деньги (ставка → эскроу → выплата), режимы игры и fair-play; пробует живые демо прямо на странице и уходит на регистрацию.',
        personas: ['guest'], status: 'done',
        states: [
          ['Hero + «как это работает» в 3 шага', 'done'],
          ['Анти-чит и fair-play — три слоя защиты', 'done'],
          ['Режимы игры + преимущества', 'done'],
          ['Живые демо без регистрации: матч · спектейт · пазл', 'done'],
          ['FAQ · миссия · финальный CTA', 'done'],
        ],
      },
      {
        id: 'auth', title: 'Регистрация / вход', file: 'Auth.html#signup', dev: '💻',
        preview: { src: 'Auth.html#signup', w: 1440, h: 920 },
        inter: 'Регистрируется почтой, соцсетями или кошельком; восстанавливает пароль, верифицирует e-mail; видит гео-стену, если страна не поддерживается.',
        personas: ['guest'], status: 'done',
        states: [
          ['Регистрация — чисто / e-mail занят / слабый пароль', 'done'],
          ['Вход — чисто / неверный пароль / аккаунт заблокирован', 'done'],
          ['Сброс пароля — 3 шага (запрос → письмо → новый пароль)', 'done'],
          ['Верификация e-mail + истёкшая ссылка', 'done'],
          ['Гео-блок + временный free-play режим', 'done'],
          ['Вход кошельком как первый класс', 'done'],
        ],
        previews: [
          { src: 'Auth.html#signup',        href: 'Auth.html#signup',        w: 1440, h: 920, label: 'Регистрация' },
          { src: 'Auth.html#signin/banned', href: 'Auth.html#signin/banned', w: 1440, h: 920, label: 'Аккаунт заблокирован' },
          { src: 'Auth.html#geo',           href: 'Auth.html#geo',           w: 1440, h: 920, label: 'Гео-стена' },
        ],
      },
      {
        id: 'onboard', title: 'Онбординг новичка', file: 'Onboarding.html#strength', dev: '💻',
        preview: { src: 'Onboarding.html#money', w: 1440, h: 900 },
        inter: 'Проходит 4 шага: выбирает силу игры (или импортирует рейтинг), узнаёт про эскроу и комиссию, настраивает запись и fair-play, делает первое действие.',
        personas: ['guest'], status: 'done',
        states: [
          ['Шаг 1 — сила игры / импорт рейтинга (Lichess · Chess.com)', 'done'],
          ['Шаг 2 — куда идут деньги: ставка → эскроу → выплата', 'done'],
          ['Шаг 3 — fair-play и согласие на запись', 'done'],
          ['Шаг 4 — первое действие (пазл / партия / депозит)', 'done'],
        ],
      },
    ],
  },
  {
    id: 'home', title: 'Главная и лобби игр',
    screens: [
      {
        id: 'home', title: 'Главная / Лобби', file: 'Homepage.html', dev: '💻📱',
        preview: { src: 'Homepage.html', w: 1440, h: 940 },
        inter: 'Создаёт игру со ставкой, бустит её, пополняет баланс, заходит в live-партии из ленты.',
        personas: ['guest', 'player', 'bettor'], status: 'done',
        states: [
          ['Лобби — активное', 'done'],
          ['Лобби — пустое', 'done'],
          ['Форма игры — свернута / развернута', 'done'],
          ['Маркетинг — minimized / full', 'done'],
          ['Boost-флоу (все состояния)', 'done'],
          ['Add funds — модалка', 'done'],
          ['Toast «игра создана»', 'done'],
          ['Live-игры + фильтры + fair-play поповер', 'done'],
        ],
      },
      {
        id: 'home-resp', title: 'Адаптив главной', file: 'Responsive Preview.html', dev: '📱',
        preview: { src: 'Responsive Preview.html', w: 1440, h: 1000 },
        inter: 'Стенд: одна и та же главная в рамках iPhone 390 и iPad 834.',
        personas: ['guest', 'player'], status: 'done',
        states: [['iPhone · 390', 'done'], ['iPad · 834', 'done']],
      },
    ],
  },
  {
    id: 'game', title: 'Игра и матчмейкинг',
    screens: [
      {
        id: 'game-match', title: 'Матчмейкинг', file: 'Game Flow.html#searching', dev: '💻',
        personas: ['player'], status: 'done',
        inter: 'Ждёт подбора соперника под ставку и контроль; может отменить поиск или принять матч.',
        previews: [
          { src: 'Game Flow.html?embed#searching',   href: 'Game Flow.html#searching',   w: 1440, h: 900, label: 'Поиск соперника' },
          { src: 'Game Flow.html?embed#match-found', href: 'Game Flow.html#match-found', w: 1440, h: 900, label: 'Соперник найден' },
          { src: 'Game Flow.html?embed#await-bet',   href: 'Game Flow.html#await-bet',   w: 1440, h: 900, label: 'Ожидание ставки соперника' },
        ],
        states: [
          ['Поиск соперника', 'done'],
          ['Соперник найден', 'done'],
          ['Ожидание ставки соперника', 'done'],
        ],
      },
      {
        id: 'game-waiting', title: 'Ожидание старта', file: 'Chess.Pro - Game (Improved).html?bench&phase=waiting', dev: '💻📱',
        preview: { src: 'Chess.Pro - Game (Improved).html?bench&phase=waiting', w: 1440, h: 940 },
        inter: 'Ждёт подключения соперника; часы стоят на стартовом времени, можно отменить игру.',
        personas: ['player'], status: 'done',
        states: [['Waiting room — соперник подключается', 'done'], ['Часы на стартовом времени', 'done']],
      },
      {
        id: 'game-live', title: 'Партия — live', file: 'Chess.Pro - Game (Improved).html?bench&phase=live', dev: '💻📱',
        preview: { src: 'Chess.Pro - Game (Improved).html?bench&phase=live', w: 1440, h: 940 },
        inter: 'Делает ходы, следит за часами и видео соперника, пишет в чат; может предложить ничью или сдаться.',
        personas: ['player', 'bettor'], status: 'done',
        states: [
          ['Ваш ход / ход соперника', 'done'],
          ['Шах · мало времени (подсветка часов)', 'done'],
          ['Видео вкл / скрыто · голос · REC', 'done'],
          ['Чат партии', 'done'],
          ['Моб. вкладки Game / Chat', 'done'],
          ['Layout stacked / split (моб.)', 'done'],
          ['Предложение ничьей', 'done'],
          ['Соперник отключился', 'done'],
        ],
        previews: [
          { src: 'Game Flow.html?embed#draw-offer', href: 'Game Flow.html#draw-offer', w: 1440, h: 900, label: 'Предложение ничьей' },
          { src: 'Game Flow.html?embed#disconnect', href: 'Game Flow.html#disconnect', w: 1440, h: 900, label: 'Соперник отключился' },
        ],
      },
      {
        id: 'game-finished', title: 'Партия — завершена', file: 'Game - Finished.html', dev: '💻📱',
        preview: { src: 'Game - Finished.html', w: 1440, h: 940 },
        inter: 'Видит итог партии, листает анализ партии, запускает реванш.',
        personas: ['player', 'bettor'], status: 'done',
        states: [
          ['Победа / поражение', 'done'],
          ['Анализ партии', 'done'],
          ['Ничья — ставки возвращены', 'done'],
          ['Партия прервана — возврат', 'done'],
        ],
        previews: [
          { src: 'Game Flow.html?embed#draw',    href: 'Game Flow.html#draw',    w: 1440, h: 900, label: 'Ничья — возврат ставок' },
          { src: 'Game Flow.html?embed#aborted', href: 'Game Flow.html#aborted', w: 1440, h: 900, label: 'Прервана — возврат' },
        ],
      },
      {
        id: 'game-resp', title: 'Адаптив игры (стенд)', file: 'Chess.Pro - Responsive.html', dev: '📱',
        preview: { src: 'Chess.Pro - Responsive.html', w: 1440, h: 1100 },
        inter: 'Стенд: фазы, роли, исходы и вкладки переключаются контролами, состояние живёт в URL.',
        personas: ['player', 'bettor'], status: 'done',
        states: [['Phone + tablet × все фазы', 'done'], ['Все вкладки и роли через URL', 'done']],
      },
      {
        id: 'game-flow', title: 'Кликабельный игровой флоу (стенд)', file: 'Game Flow.html', dev: '💻📱',
        personas: ['player', 'bettor'], status: 'done',
        preview: { src: 'Game Flow.html', w: 1440, h: 900 },
        inter: 'Проходит весь цикл кликами: поиск → матч → партия → исходы → анализ; индекс экранов слева.',
        states: [['18 экранов игрового цикла', 'done'], ['Прямые ссылки через #hash', 'done'], ['Мобильные: play', 'done']],
      },
    ],
  },
  {
    id: 'bets', title: 'Спектейт',
    screens: [
      {
        id: 'watch', title: 'Watch-хаб: все live-партии', file: 'Watch.html', dev: '💻',
        preview: { src: 'Watch.html', w: 1440, h: 1020 },
        inter: 'Находит партию для просмотра: фильтрует по режиму, пулу и рейтингу; смотрит featured-доску, топ-пулы и топ-заработок дня.',
        personas: ['bettor', 'guest'], status: 'done',
        states: [
          ['Featured-партия дня + живой чат', 'done'],
          ['Сетка live-партий + карточки board-first', 'done'],
          ['Фильтры: режим · пул · рейтинг', 'done'],
          ['Топ-пулы и топ-заработок дня', 'done'],
          ['Пиковый вечер / тихая ночь (расписание турниров)', 'done'],
          ['Tweaks: плотность · featured · rail · акцент', 'done'],
        ],
      },
      {
        id: 'game-spectate', title: 'Спектейт партии', file: 'Game - Spectate.html', dev: '💻📱',
        preview: { src: 'Game - Spectate.html', w: 1440, h: 940 },
        inter: 'Следит за чужой партией в прямом эфире: доска, ходы, список зрителей и чат.',
        personas: ['bettor'], status: 'done',
        states: [['Список зрителей и чат', 'done'], ['Роль зрителя в improved-версии', 'done']],
      },
    ],
  },
  {
    id: 'puzzles', title: 'Пазлы за деньги',
    screens: [
      {
        id: 'puzzles-hub', title: 'Хаб пазлов', file: 'index.html', dev: '💻📱',
        preview: { src: 'index.html', w: 1440, h: 940 },
        inter: 'Выбирает режим и ставку, смотрит лидеров и live-ленту, пробует бесплатно.',
        personas: ['puzzler', 'guest'], status: 'done',
        states: [
          ['Режимы и ставки', 'done'],
          ['Лидеры · live-лента · статистика', 'done'],
          ['Бесплатная игра', 'done'],
        ],
      },
      {
        id: 'puzzles-entry', title: 'Вход в сессию', file: 'index.html', dev: '💻📱',
        inter: 'Выбирает ставку в модалке; при нехватке средств уходит в пополнение.',
        personas: ['puzzler'], status: 'done',
        states: [['Выбор ставки (модалка)', 'done'], ['Недостаточно средств → Add funds', 'done']],
      },
      {
        id: 'puzzles-solve', title: 'Решение', file: 'index.html', dev: '💻📱',
        inter: 'Решает задачи на время, копит серию, следит за прогрессом сессии.',
        personas: ['puzzler'], status: 'done',
        states: [['Таймер · серия · прогресс', 'done'], ['Верный / неверный ход', 'done']],
      },
      {
        id: 'puzzles-result', title: 'Результат сессии', file: 'index.html', dev: '💻📱',
        inter: 'Видит выигрыш или проигрыш и запускает новую сессию.',
        personas: ['puzzler'], status: 'done',
        states: [['Выигрыш / проигрыш', 'done'], ['Играть ещё (с проверкой баланса)', 'done']],
      },
      {
        id: 'puzzles-frames', title: 'Фикс-фреймы 1440 / 390', file: 'Puzzles Frames.html', dev: '💻📱',
        preview: { src: 'Puzzles Frames.html', w: 1440, h: 1050 },
        inter: 'Стенд: фикс-фреймы хаба для Figma-импорта и Flutter-передачи.',
        personas: ['puzzler'], status: 'done',
        states: [['Desktop 1440 — для Figma', 'done'], ['Mobile 390 — для Flutter', 'done']],
      },
    ],
  },
  {
    id: 'wallet', title: 'Кошелёк и платежи',
    screens: [
      {
        id: 'deposit', title: 'Депозит — полный флоу', file: 'Deposit.html#amount', dev: '💻📱',
        preview: { src: 'Deposit.html#amount', w: 1440, h: 1000 },
        inter: 'Пополняет баланс в USDT/USDC: выбирает сеть и сумму, видит комиссию и зачисление, шлёт перевод и следит за подтверждениями сети.',
        personas: ['player', 'puzzler', 'bettor'], status: 'done',
        states: [
          ['Сумма — валюта, сеть (TRC-20 / ERC-20 / Polygon), комиссия, лимит дня', 'done'],
          ['Ожидание перевода — QR, адрес, таймер', 'done'],
          ['Подтверждения сети — live-прогресс', 'done'],
          ['Зачислено — новый баланс', 'done'],
          ['Ошибки: недоплата · переплата · адрес истёк · отклонено', 'done'],
          ['История пополнений', 'done'],
        ],
        previews: [
          { src: 'Deposit.html#amount',  href: 'Deposit.html#amount',  w: 1440, h: 1000, label: 'Сумма и сеть' },
          { src: 'Deposit.html#pay',     href: 'Deposit.html#pay',     w: 1440, h: 1000, label: 'Ожидание перевода' },
          { src: 'Deposit.html#success', href: 'Deposit.html#success', w: 1440, h: 1000, label: 'Зачислено' },
        ],
      },
      {
        id: 'withdraw', title: 'Вывод средств + KYC', file: 'Withdraw.html#form', dev: '💻📱',
        preview: { src: 'Withdraw.html#form', w: 1440, h: 1080 },
        inter: 'Выводит выигрыш: видит доступный / эскроу / в обработке баланс, проверяет адрес, проходит 2FA, следит за статусом; при превышении без-KYC лимита — проходит проверку личности.',
        personas: ['player', 'puzzler', 'bettor'], status: 'done',
        states: [
          ['Форма — балансы, валидация адреса, лимиты дня и без-KYC', 'done'],
          ['Подтверждение — сводка + 2FA (код / письмо)', 'done'],
          ['Статус-таймлайн: в очереди → обработка → отправлено → зачислено', 'done'],
          ['Ручная проверка (anti-fraud hold) с объяснением', 'done'],
          ['KYC: запрос → на проверке → одобрено / отклонено', 'done'],
          ['Ошибки: неверный адрес · превышен лимит', 'done'],
          ['История выводов', 'done'],
        ],
        previews: [
          { src: 'Withdraw.html#form',          href: 'Withdraw.html#form',          w: 1440, h: 1080, label: 'Форма вывода' },
          { src: 'Withdraw.html#status-review', href: 'Withdraw.html#status-review', w: 1440, h: 1080, label: 'Ручная проверка' },
          { src: 'Withdraw.html#kyc-gate',      href: 'Withdraw.html#kyc-gate',      w: 1440, h: 1080, label: 'KYC' },
        ],
      },
      {
        id: 'wallet-in-site', title: 'Кошелёк внутри сайта', file: 'Wallet Integration.html', dev: '💻',
        preview: { src: 'Wallet Integration.html#wallet', w: 1440, h: 940 },
        inter: 'Управляет деньгами не уходя со страницы: поповер баланса в шапке и роутируемая модалка депозита/вывода поверх любой страницы; вход в депозит — из ставки, которую не покрыть.',
        personas: ['player', 'puzzler', 'bettor'], status: 'done',
        states: [
          ['Поповер баланса: доступно · эскроу · в обработке', 'done'],
          ['Контекстный вход в депозит из формы создания игры', 'done'],
          ['Депозит-модалка поверх страницы (deep-link через hash)', 'done'],
          ['Вывод-модалка поверх страницы', 'done'],
        ],
      },
    ],
  },
  {
    id: 'tour', title: 'Турниры',
    screens: [
      {
        id: 'tournaments', title: 'Лобби турниров', file: 'Tournaments.html', dev: '💻',
        preview: { src: 'Tournaments.html', w: 1440, h: 1000 },
        inter: 'Фильтрует расписание по периодам, открывает турнир, запускает визард создания.',
        personas: ['player', 'organizer', 'bettor'], status: 'done',
        states: [
          ['День / Неделя / Месяц', 'done'],
          ['Список / сетка-таймлайн', 'done'],
          ['Фильтр «мои турниры»', 'done'],
          ['Top-10 · моя статистика · FAQ · трансляции', 'done'],
        ],
      },
      {
        id: 'tour-create', title: 'Визард создания', file: 'Tournaments.html', dev: '💻',
        inter: 'Проходит 5 шагов: формат → призы → спонсорство → правила → обзор (модалка в лобби).',
        personas: ['organizer'], status: 'done',
        states: [
          ['5 шагов: формат → призы → спонсорство → правила → обзор', 'done'],
          ['Фонд / спонсорский тип', 'done'],
        ],
      },
      {
        id: 'tournament', title: 'Страница турнира', file: 'Tournament v3.html', dev: '💻',
        preview: { src: 'Tournament v3.html', w: 1440, h: 1000 },
        inter: 'Регистрируется, проверяет условия входа, следит за парами и таблицей, общается в чате.',
        personas: ['player', 'organizer', 'bettor', 'sponsor'], status: 'done',
        states: [
          ['Upcoming / Live / Finished', 'done'],
          ['Участвую / не участвую', 'done'],
          ['Фонд / спонсорский', 'done'],
          ['Приватный + инвайт', 'done'],
          ['Условия входа: выполнены / нет · late join', 'done'],
          ['Пары · таблица · моя позиция · ставки · чат', 'done'],
        ],
      },
      {
        id: 'tour-mobile', title: 'Адаптив турниров (стенд)', file: 'Tournaments - Mobile Preview.html', dev: '📱',
        preview: { src: 'Tournaments - Mobile Preview.html', w: 1440, h: 1100 },
        inter: 'Стенд: лобби турниров и страница турнира в реальных мобильных ширинах.',
        personas: ['player', 'organizer'], status: 'done',
        states: [['Лобби турниров — phone', 'done'], ['Страница турнира — phone', 'done']],
      },
      {
        id: 'gap-tour-admin', title: 'Панель организатора (live)', file: null, dev: '',
        personas: ['organizer'], status: 'none', states: [],
        need: 'Управление идущим турниром: старт/пауза тура, снятие игрока, споры, ручная корректировка пар.',
      },
    ],
  },
  {
    id: 'profile', title: 'Профиль и социальное',
    screens: [
      {
        id: 'profile', title: 'Профиль', file: 'Profile.html', dev: '💻',
        preview: { src: 'Profile.html', w: 1440, h: 1000 },
        inter: 'Смотрит статистику, историю партий и трофеи, управляет друзьями, заходит в баланс.',
        personas: ['player', 'moderator'], status: 'done',
        states: [
          ['Свой / чужой (visitor)', 'done'],
          ['Вкладки: Overview · Games · Trophies · Friends', 'done'],
          ['Reputation: норма / warning / restricted', 'done'],
          ['Balance (только свой)', 'done'],
          ['Friend: нет / запрос / друзья', 'done'],
        ],
      },
      {
        id: 'tribunal', title: 'Трибунал', file: 'Profile.html', dev: '💻',
        inter: 'Разбирает кейсы fair-play и голосует по нарушениям (раздел внутри профиля).',
        personas: ['moderator', 'player'], status: 'done',
        states: [
          ['Список открытых кейсов', 'done'],
          ['Кейс — разбор и голосование', 'done'],
          ['Режим модератора вкл / выкл', 'done'],
        ],
      },
      {
        id: 'referrals', title: 'Реферальная программа', file: 'Referrals.html', dev: '💻',
        preview: { src: 'Referrals.html', w: 1440, h: 1100 },
        inter: 'Делится персональной ссылкой и кодом, следит за воронкой «приглашён → зарегистрировался → активен», копит и выводит награды, сравнивает себя в лидерборде рефереров с контролем приватности; на этой механике держится виральность и юнит-экономика.',
        personas: ['player'], status: 'done',
        states: [
          ['Обзор — персональная ссылка, код, share, как работает награда', 'done'],
          ['Воронка: приглашено → зарегистрировалось → активны (играют на ставку)', 'done'],
          ['Награды: доступно к выводу · в обработке · накоплено · история начислений', 'done'],
          ['Лидерборд рефереров: имя / аноним / скрыт (приватность)', 'done'],
          ['Пустое состояние — ещё никого не пригласил, понятный первый шаг', 'done'],
        ],
      },
      {
        id: 'players', title: 'Игроки / рейтинг', file: 'Players.html', dev: '💻',
        preview: { src: 'Players.html', w: 1440, h: 1000 },
        inter: 'Ищет и фильтрует игроков, открывает профиль из hover-карточки, вызывает на партию.',
        personas: ['player', 'bettor', 'guest'], status: 'done',
        states: [['Фильтры и поиск', 'done'], ['Hover-карточка игрока', 'done'], ['Боковая панель', 'done']],
      },
      {
        id: 'settings', title: 'Настройки', file: 'Settings.html', dev: '💻',
        preview: { src: 'Settings.html', w: 1440, h: 1000 },
        inter: 'Меняет профиль, игру, приватность и платежи; всё сохраняется автоматически.',
        personas: ['player'], status: 'done',
        states: [
          ['7 секций: профиль · игра · приватность · уведомления · платежи · безопасность · закрытие', 'done'],
          ['Автосохранение (toast)', 'done'],
        ],
      },
      {
        id: 'responsible', title: 'Ответственная игра', file: 'Responsible Gaming.html', dev: '💻',
        preview: { src: 'Responsible Gaming.html', w: 1440, h: 1050 },
        inter: 'Ставит лимиты на депозит/ставку/проигрыш (с задержкой 24 ч на повышение), включает reality-check, берёт тайм-аут или самоисключение; видит, как лимиты срабатывают при депозите и создании игры.',
        personas: ['player'], status: 'done',
        states: [
          ['Лимиты: депозит / ставка / проигрыш + задержка 24 ч на повышение', 'done'],
          ['Reality-check (превью диалога)', 'done'],
          ['Тайм-аут активен / самоисключение (takeover-панель)', 'done'],
          ['Лимит при депозите: близко / достигнут', 'done'],
          ['Лимит при создании игры: ставка / проигрыш', 'done'],
        ],
      },
      {
        id: 'notifications', title: 'Центр уведомлений', file: 'Notifications.html', dev: '💻📱',
        preview: { src: 'Notifications.html', w: 1440, h: 1000 },
        inter: 'Колокольчик в шапке: видит ход соперника, итог партии, старт турнира, решение трибунала; каждый тип ведёт на реальный экран.',
        personas: ['player', 'bettor', 'organizer'], status: 'done',
        states: [
          ['Десктоп: колокольчик + дропдаун, группы Today / Earlier', 'done'],
          ['Мобайл: полноэкранный список', 'done'],
          ['Инбокс: непрочитанные / всё прочитано / пусто', 'done'],
          ['Приоритеты P1 «действуй» · P2 «деньги» · P3 «к сведению»', 'done'],
          ['Настройки push/email по типам', 'done'],
          ['Карта маршрутизации: каждый тип → свой экран', 'done'],
        ],
      },
      {
        id: 'gap-chat', title: 'Личные сообщения', file: null, dev: '',
        personas: ['player'], status: 'none', states: [],
        need: 'Переписка с другом, инвайт в партию из чата. Список друзей и вызов есть — диалога нет.',
      },
    ],
  },
  {
    id: 'sponsor', title: 'Спонсорство',
    screens: [
      {
        id: 'sponsor-page', title: 'Страница спонсора', file: 'Sponsor Page.html', dev: '💻',
        preview: { src: 'Sponsor Page.html', w: 1600, h: 1050 },
        inter: 'Сравнивает три варианта страницы бренда на одном канвасе.',
        personas: ['sponsor', 'player'], status: 'done',
        states: [['Вариант A — brand hero', 'done'], ['Вариант B — profile rail', 'done'], ['Вариант C — showcase', 'done']],
      },
      {
        id: 'sponsor-packages', title: 'Пакеты и размещения', file: 'Sponsor Page.html', dev: '💻',
        inter: 'Выбирает пакет self-serve и места размещения по карте сайта.',
        personas: ['sponsor'], status: 'done',
        states: [['Пакеты · self-serve', 'done'], ['Карта всех размещений на сайте', 'done']],
      },
      {
        id: 'sponsor-flow', title: 'Запуск спонсорского турнира', file: 'Sponsor Page.html', dev: '💻',
        inter: 'Проходит 7 шагов запуска и видит карту видимости бренда.',
        personas: ['sponsor'], status: 'done',
        states: [['Флоу запуска — 7 шагов', 'done'], ['Карта видимости бренда', 'done']],
      },
      {
        id: 'gap-sponsor-report', title: 'Кабинет бренда', file: null, dev: '',
        personas: ['sponsor'], status: 'none', states: [],
        need: 'Аналитика после турнира: охват, клики, участники; биллинг и повторный запуск.',
      },
    ],
  },
  {
    id: 'system', title: 'Системное и состояния',
    screens: [
      {
        id: 'fairplay', title: 'Fair-play: бан и апелляция', file: 'Fairplay - Ban and Appeal.html', dev: '💻',
        preview: { src: 'Fairplay - Ban and Appeal.html', w: 1440, h: 1000 },
        inter: 'Заблокированный игрок видит причину, судьбу баланса и срок, подаёт апелляцию свежей панели; пострадавшему ставка и рейтинг возвращаются автоматически. Встроено и в Profile.html (Reputation → Suspended).',
        personas: ['player', 'moderator'], status: 'done',
        states: [
          ['Warning / restricted в профиле', 'done'],
          ['Блокировка при входе — 30 дней / навсегда', 'done'],
          ['Подача апелляции + доказательства', 'done'],
          ['Статус рассмотрения — таймлайн 72 ч', 'done'],
          ['Решение — удовлетворена / отклонена', 'done'],
          ['Пострадавший — тост + карточка в истории', 'done'],
        ],
      },
      {
        id: 'errors', title: 'Ошибки и пустоты', file: 'Errors & System States.html#you-dc', dev: '💻',
        preview: { src: 'Errors & System States.html#maintenance', w: 1440, h: 960 },
        inter: 'Видит, что происходит с деньгами при сбоях: потеря соединения в своей партии, отключение соперника, 404, технические работы и пустые состояния — везде «где мои деньги» отвечается первым.',
        personas: ['player', 'guest'], status: 'done',
        states: [
          ['Своя партия: потеря связи → reconnect / форфейт с расчётом пота', 'done'],
          ['Соперник офлайн → победа по abandonment (зеркальный расчёт)', 'done'],
          ['404 — «эта клетка вне доски»', 'done'],
          ['Технические работы — деньги и партии не тронуты, 24-ч гарантия', 'done'],
          ['Пустые: нет турниров · тихое лобби · нет истории партий', 'done'],
        ],
        previews: [
          { src: 'Errors & System States.html?embed#you-dc',       href: 'Errors & System States.html#you-dc',       w: 1440, h: 920, label: 'Потеря соединения' },
          { src: 'Errors & System States.html?embed#maintenance',  href: 'Errors & System States.html#maintenance',  w: 1440, h: 920, label: 'Тех. работы' },
          { src: 'Errors & System States.html?embed#empty-lobby',  href: 'Errors & System States.html#empty-lobby',  w: 1440, h: 920, label: 'Пустое лобби' },
        ],
      },
      {
        id: 'gap-mobile', title: 'Мобильные версии остального', file: null, dev: '📱',
        personas: ['player', 'organizer'], status: 'part',
        states: [['Игра, пазлы — есть', 'done'], ['Главная — превью', 'done'], ['Турниры — превью', 'done'], ['Уведомления — есть', 'done']],
        need: 'Нет мобильных: профиль, настройки, игроки, спонсор, кошелёк (депозит/вывод адаптируются, но отдельного стенда нет).',
      },
      {
        id: 'gap-admin', title: 'Админ-панель платформы', file: null, dev: '',
        personas: ['moderator'], status: 'none', states: [],
        need: 'Пользователи, транзакции, споры по ставкам, конфигурация комиссий. Можно отложить — но решить, нужна ли в MVP.',
      },
    ],
  },
];

// ---- Пользовательские пути (шаг = [screenId, подпись]) -------------------
const M_JOURNEYS = {
  guest: [
    ['landing', 'Промо-лендинг'],
    ['home', 'Попадает на главную'],
    ['puzzles-hub', 'Пробует бесплатный пазл'],
    ['auth', 'Регистрация'],
    ['onboard', 'Онбординг'],
    ['deposit', 'Первый депозит'],
    ['game-live', 'Первая партия'],
  ],
  player: [
    ['home', 'Лобби игр'],
    ['home', 'Создаёт игру со ставкой'],
    ['game-match', 'Поиск соперника'],
    ['game-waiting', 'Ожидание старта'],
    ['game-live', 'Партия'],
    ['game-finished', 'Результат'],
    ['game-finished', 'Анализ'],
    ['profile', 'Профиль и баланс'],
    ['referrals', 'Зовёт друзей играть'],
    ['withdraw', 'Вывод выигрыша'],
  ],
  puzzler: [
    ['puzzles-hub', 'Хаб пазлов'],
    ['puzzles-entry', 'Ставка'],
    ['puzzles-solve', 'Решение'],
    ['puzzles-result', 'Результат'],
    ['deposit', 'Пополнение'],
  ],
  bettor: [
    ['home', 'Live-лента на главной'],
    ['watch', 'Watch-хаб'],
    ['game-spectate', 'Спектейт партии'],
    ['notifications', 'Уведомление о любимом игроке'],
  ],
  organizer: [
    ['tournaments', 'Лобби турниров'],
    ['tour-create', 'Визард — 5 шагов'],
    ['tournament', 'Турнир: upcoming'],
    ['tournament', 'Турнир: live'],
    ['gap-tour-admin', 'Управление live'],
    ['tournament', 'Финиш и призы'],
  ],
  sponsor: [
    ['sponsor-page', 'Страница бренда'],
    ['sponsor-packages', 'Выбор пакета'],
    ['sponsor-flow', 'Запуск турнира — 7 шагов'],
    ['tournament', 'Спонсорский турнир'],
    ['gap-sponsor-report', 'Отчёт и аналитика'],
  ],
  moderator: [
    ['profile', 'Чужой профиль — жалоба'],
    ['tribunal', 'Список кейсов'],
    ['tribunal', 'Разбор кейса'],
    ['fairplay', 'Санкция и апелляция'],
    ['gap-admin', 'Админ-панель'],
  ],
};

Object.assign(window, { M_PERSONAS, M_AREAS, M_JOURNEYS });
