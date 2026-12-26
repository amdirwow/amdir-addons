local L =  LibStub:GetLibrary("AceLocale-3.0"):NewLocale("Grid2Options", "ruRU")
if not L then return end

--{{{ General options
L["GRID2_WELCOME"] = "Ласкаво просимо до Grid2"
-- L["GRID2_DESC"] = ""

L["General Settings"] = "Основні налаштування"

L["statuses"] = "Статуси"
-- L["indicators"] = ""

L["Frames"] = "Фрейми"
L["frame"] = "Фрейм"

-- L["Default Font"] = ""

L["Invert Bar Color"] = "Інвертувати колір смуги"
L["Swap foreground/background colors on bars."] = "Міняє місцями кольори переднього плану/фону на смугах."

L["Background Color"] = "Колір фону"
L["Sets the background color of each unit frame"] = "Встановлює колір фону для кожного фрейма юніта"

L["Mouseover Highlight"] = "Підсвічування при наведенні миші"
L["Toggle mouseover highlight."] = "Увімк./вимк. підсвічування при наведенні курсора миші."

L["Show Tooltip"] = "Показувати підказку"
L["Show unit tooltip.  Choose 'Always', 'Never', or 'OOC'."] = "Показувати підказку юніта. Оберіть 'Завжди', 'Ніколи' або 'Поза боєм'."
L["Always"] = "Завжди"
L["Never"] = "Ніколи"
L["OOC"] = "Поза боєм"

L["Background Texture"] = "Текстура фону"
L["Select the frame background texture."] = "Виберіть текстуру фону фрейма"

L["Tile"] = "Заповнення (тайлінг)"
L["Tile the background texture."] = "Заповнювати фонову текстуру плиткою"

L["Tile size"] = "Розмір тайлу"
L["The size of the texture pattern."] = "Розмір шаблону текстури."

L["Inner Border Size"] = "Розмір внутрішньої рамки"
L["Sets the size of the inner border of each unit frame"] = "Встановлює розмір внутрішньої рамки для кожного фрейма юніта"

L["Inner Border Color"] = "Колір внутрішньої рамки"
L["Sets the color of the inner border of each unit frame"] = "Встановлює колір внутрішньої рамки для кожного фрейма юніта"

L["Frame Width"] = "Ширина фрейма"
L["Adjust the width of each unit's frame."] = "Налаштовує ширину фрейма кожного юніта."

L["Frame Height"] = "Висота фрейма"
L["Adjust the height of each unit's frame."] = "Налаштовує висоту фрейма кожного юніта."

L["Orientation of Frame"] = "Орієнтація фрейма"
L["Set frame orientation."] = "Налаштувати орієнтацію фрейма."
L["VERTICAL"] = "ВЕРТИКАЛЬНО"
L["HORIZONTAL"] = "ГОРИЗОНТАЛЬНО"

L["Orientation of Text"] = "Орієнтація тексту"
L["Set frame text orientation."] = "Встановити орієнтацію тексту у фреймах"

L["Show Frame"] = "Показувати фрейм"
L["Sets when the Grid is visible: Choose 'Always', 'Grouped', or 'Raid'."] = "Встановлює, коли Grid видимий: 'Завжди', 'Група' або 'Рейд'."
L["Always"] = "Завжди"
L["Grouped"] = "Група"
L["Raid"] = "Рейд"

L["Layout Anchor"] = "Якір розкладки"
L["Sets where Grid is anchored relative to the screen."] = "Налаштовує, де Grid закріплено відносно екрана."

L["Horizontal groups"] = "Групи горизонтально"
L["Switch between horzontal/vertical groups."] = "Перемикає групи між горизонтальним/вертикальним розташуванням."
L["Clamped to screen"] = "У межах екрана"
L["Toggle whether to permit movement out of screen."] = "Дозволяти/забороняти переміщення за межі екрана."
L["Frame lock"] = "Закріпити фрейм"
L["Locks/unlocks the grid for movement."] = "Блокує/розблоковує Grid для переміщення."
L["Click through the Grid Frame"] = "Клік крізь фрейм Grid"
L["Allows mouse click through the Grid Frame."] = "Дозволяє клікати мишею крізь фрейм Grid."

L["Display"] = "Відображення"
L["Padding"] = "Відступи"
L["Adjust frame padding."] = "Налаштування відступів фрейма."
L["Spacing"] = "Інтервал"
L["Adjust frame spacing."] = "Налаштування інтервалу між фреймами."
L["Scale"] = "Масштаб"
L["Adjust Grid scale."] = "Налаштування масштабу Grid."

L["Group Anchor"] = "Якір групи"
L["Position and Anchor"] = "Позиція та якір"
L["Sets where groups are anchored relative to the layout frame."] = "Налаштовує, де групи закріплені відносно фрейма розкладки."
L["Resets the layout frame's position and anchor."] = "Скидає позицію та якір фрейма розкладки."

-- L["Frame Strata"] = ""
-- L["Sets the strata in which the layout frame should be layered."] = ""
-- L["BACKGROUND"] = ""
-- L["LOW"] = ""
-- L["MEDIUM"] = ""
-- L["HIGH"] = ""

--blink
L["Misc"] = "Різне"
L["blink"] = "Мерехтіння"
L["Blink effect"] = "Ефект мерехтіння"
L["Select the type of Blink effect used by Grid2."] = "Виберіть тип ефекту мерехтіння, який використовує Grid2."
L["None"] = "Немає"
L["Blink"] = "Мерехтіння"
L["Flash"] = "Спалах"
L["Blink Frequency"] = "Частота мерехтіння"
L["Adjust the frequency of the Blink effect."] = "Налаштування частоти мерехтіння."

-- debugging & maintenance
L["debugging"] = "Налагодження"
L["Module debugging menu."] = "Меню налагодження модуля."
L["Debug"] = "Налагодження"
L["Reset"] = "Скидання"
L["Reset and ReloadUI."] = "Скинути та перезавантажити UI"
L["Reset Setup"] = "Скинути налаштування"
L["Reset current setup and ReloadUI."] = "Скинути поточні налаштування та перезавантажити UI."
L["Reset Indicators"] = "Скидання індикаторів"
L["Reset indicators to defaults."] = "Скинути індикатори до стандартних."
L["Reset Locations"] = "Скидання розташувань"
L["Reset locations to the default list."] = "Скинути розташування до списку за замовчуванням."
L["Reset to defaults."] = "Скинути значення до стандартних."
L["Reset Statuses"] = "Скидання статусів"
L["Reset statuses to defaults."] = "Скинути статуси до стандартних."

L["Warning! This option will delete all settings and profiles, are you sure ?"] = "Увага! Ця опція видалить усі налаштування та профілі. Ви впевнені?"

L["About"] = "Про аддон"

--{{{ Layouts options
L["Layouts"] = "Розкладки"
L["layout"] = "Розкладка"
L["Layouts for each type of groups you're in."] = "Розкладки для кожного типу груп, у яких ви перебуваєте."
L["Layout Settings"] = "Налаштування розкладки"
L["Solo Layout"] = "Розкладка соло"
L["Select which layout to use for solo."] = "Виберіть розкладку для соло."
L["Party Layout"] = "Розкладка групи"
L["Select which layout to use for party."] = "Виберіть розкладку для групи."
L["Raid %s Layout"] = "Розкладка рейду на %s ос."
L["Select which layout to use for %s person raids."] = "Виберіть розкладку для рейдів на %s ос."
L["Battleground Layout"] = "Розкладка для полів бою"
L["Select which layout to use for battlegrounds."] = "Виберіть розкладку для полів бою."
L["Arena Layout"] = "Розкладка для арени"
L["Select which layout to use for arenas."] = "Виберіть розкладку для арен."
L["Name"] = "Назва"

--{{{ Miscelaneous
L["New"] = "Новий"
L["Order"] = "Порядок"
L["Delete"] = "Видалити"
L["Color"] = "Колір"
L["Color %d"] = "Колір %d"
L["Color for %s."] = "Колір для %s."
L["Font"] = "Шрифт"
L["Adjust the font settings"] = "Налаштування шрифту."
L["Border"] = "Рамка"
L["Background"] = "Фон"
L["Adjust border color and alpha."] = "Налаштування кольору рамки та прозорості."
L["Adjust background color and alpha."] = "Налаштування кольору фону та прозорості."
L["Opacity"] = "Непрозорість"
L["Set the opacity."] = "Встановити непрозорість"
L["<CharacterOnlyString>"] = "<CharacterOnlyString>"
L["Options for %s."] = "Опції для %s."

--{{{ Indicator management
L["New Indicator"] = "Новий індикатор"
L["Create a new indicator."] = "Створити новий індикатор."
L["Name of the new indicator"] = "Назва нового індикатора"
L["Appearance"] = "Зовнішній вигляд"
L["Adjust the border size of the indicator."] = "Налаштування розміру рамки індикатора."
L["Reverse Cooldown"] = "Інвертувати відновлення"
L["Set cooldown to become darker over time instead of lighter."] = "Робити відновлення темнішим з часом замість світлішого."
L["Cooldown"] = "Відновлення"

L["Scale"] = "Масштаб"

L["Type"] = "Тип"
L["Type of indicator"] = "Тип індикатора"
L["Type of indicator to create"] = "Тип індикатора для створення"

L["Text Length"] = "Довжина тексту"
L["Maximum number of characters to show."] = "Максимальна кількість символів для відображення"
L["Font Size"] = "Розмір шрифту"
L["Adjust the font size."] = "Налаштування розміру шрифту."
L["Size"] = "Розмір"
L["Adjust the size of the indicator."] = "Налаштування розміру індикатора."

L["Frame Texture"] = "Текстура фрейма"

L["Show stack"] = "Показувати стаки"
L["Show the number of stacks."] = "Показує кількість стака(ів)."
L["Show duration"] = "Тривалість"
L["Show the time remaining."] = "Показувати час, що залишився."

L["Orientation of the Bar"] = "Орієнтація смуги"
L["Set status bar orientation."] = "Встановити орієнтацію смуги статусу"
L["DEFAULT"] = "ЗА ЗАМОВЧУВАННЯМ"
L["Frame Level"] = "Рівень фрейма"
L["Bars with higher numbers always show up on top of lower numbers."] = "Смуги з більшими номерами завжди відображаються поверх смуг із меншими номерами"
L["Bar Width"] = "Ширина смуги"
L["Choose zero to set the bar to the same width as parent frame"] = "Виберіть 0, щоб зробити ширину смуги рівною ширині батьківського фрейма"
L["Bar Height"] = "Висота смуги"
L["Choose zero to set the bar to the same height as parent frame"] = "Виберіть 0, щоб зробити висоту смуги рівною висоті батьківського фрейма"

L["Border Size"] = "Розмір рамки"
L["Adjust the border of each unit's frame."] = "Налаштування рамки фрейма кожного юніта."
L["Border Background Color"] = "Колір фону рамки"
L["Adjust border background color and alpha."] = "Налаштування кольору та прозорості фону рамки"

L["Select statuses to display with the indicator"] = "Виберіть статуси, які будуть відображатися індикатором."
L["Available Statuses"] = "Доступні статуси"
L["Available statuses you may add"] = "Доступні статуси, які ви можете додати"
L["Current Statuses"] = "Поточні статуси"
L["Current statuses in order of priority"] = "Поточні статуси в порядку пріоритету"
L["Move the status higher in priority"] = "Перемістити статус вище за пріоритетом"
L["Move the status lower in priority"] = "Перемістити статус нижче за пріоритетом"

L["indicator"] = "індикатор"

-- indicator types
L["bar"] = "Смуга"
L["icon"] = "Іконка"
L["icons"] = "іконки"
L["multibar"] = "багатосмугова панель"
L["portrait"] = "портрет"
L["square"] = "Квадрат"
L["text"] = "Текст"

-- indicators
L["corner-top-left"] = "у верхньому лівому куті"
L["corner-top-right"] = "у верхньому правому куті"
L["corner-bottom-right"] = "у нижньому правому куті"
L["corner-bottom-left"] = "у нижньому лівому куті"
L["side-top"] = "по краю зверху"
L["side-right"] = "по краю справа"
L["side-bottom"] = "по краю знизу"
L["side-left"] = "по краю зліва"
L["text-up"] = "текст зверху"
L["text-down"] = "текст знизу"
L["icon-left"] = "іконка зліва"
L["icon-center"] = "іконка по центру"
L["icon-right"] = "іконка справа"

-- locations
L["CENTER"] = "ЦЕНТР"
L["TOP"] = "ВЕРХ"
L["BOTTOM"] = "НИЗ"
L["LEFT"] = "ЛІВОРУЧ"
L["RIGHT"] = "ПРАВОРУЧ"
L["TOPLEFT"] = "ВГОРІ ЛІВОРУЧ"
L["TOPRIGHT"] = "ВГОРІ ПРАВОРУЧ"
L["BOTTOMLEFT"] = "ВНИЗУ ЛІВОРУЧ"
L["BOTTOMRIGHT"] = "ВНИЗУ ПРАВОРУЧ"

L["location"] = "розташування"

L["Location"] = "Розташування"
L["Align my align point relative to"] = "Вирівняти мою точку відносно"
L["Align Point"] = "Точка вирівнювання"
L["Align this point on the indicator"] = "Вирівняти цю точку на індикаторі"
L["X Offset"] = "Зміщення по X"
L["X - Horizontal Offset"] = "X — зміщення по горизонталі"
L["Y Offset"] = "Зміщення по Y"
L["Y - Vertical Offset"] = "Y — зміщення по вертикалі"

--{{{ Statuses
L["-color"] = ":колір"
L["-mine"] = ":моє"
L["-not-mine"] = ":не моє"
L["buff-"] = "баф: "
L["debuff-"] = "дебаф: "
L["status"] = "Статус"

L["buff"] = "Баф"
L["debuff"] = "Дебаф"

L["New Buff"] = "Новий баф"
L["New Debuff"] = "Новий дебаф"
L["New Color"] = "Новий колір"
L["New Status"] = "Новий статус"
L["Delete Status"] = "Видалити статус"
L["Create a new status."] = "Створити новий статус."
L["Create Buff"] = "Створити баф"
L["Create Default Buffs"] = "Створити бафи за замовчуванням"
L["Create Default Buffs for %s."] = "Створити бафи за замовчуванням для %s."
L["Create Debuff"] = "Створити дебаф"
L["Create Color"] = "Створити колір"
L["Enabled for"] = "Увімкнено для"
L["Enable the status only if your character belong to the specified class."] = "Увімкнути статус лише якщо ваш персонаж належить до вказаного класу."

L["Threshold"] = "Поріг"
L["Threshold at which to activate the status."] = "Поріг, при якому активується статус."

L["Auras"] = "Аури"
L["Buffs"] = "Бафі"
L["Debuffs"] = "Дебафи"
L["Colors"] = "Кольори"
L["Combat"] = "Бій"

L["Show if mine"] = "Показувати якщо моє"
L["Show if not mine"] = "Показувати якщо не моє"
L["Show if missing"] = "Показувати якщо відсутнє"
L["Display status only if the buff is not active."] = "Показувати статус лише якщо баф не активний."
L["Display status only if the buff was cast by you."] = "Показувати статус лише якщо баф накладено вами."
L["Display status only if the buff was not cast by you."] = "Показувати статус лише якщо баф накладено не вами."
L["Color count"] = "Кількість кольорів"
L["Select how many colors the status must provide."] = "Виберіть, скільки кольорів має надавати статус"
L["You can include a descriptive prefix using separators \"@#>\""] = "Ви можете додати описовий префікс, використовуючи роздільники \"@#>\""
L["examples: Druid@Regrowth Chimaeron>Low Health"] = "Приклад: Druid@Regrowth Chimaeron>Low Health"

L["Class Filter"] = "Фільтр класів"
L["Show on %s."] = "Показувати на %s."
L["All Classes"] = "Усі класи"
L["Selected Classes"] = "Вибрані класи"

L["Blink Threshold"] = "Поріг мерехтіння"
L["Blink Threshold at which to start blinking the status."] = "Поріг мерехтіння, при якому статус почне мерехтіти."

L["Name or SpellId"] = "Назва або SpellId"
L["Select Type"] = "Виберіть тип"
L["Buff"] = "Баф"
L["Debuff"] = "Дебаф"
L["Buffs Group"] = "Група бафів"
L["Debuffs Group"] = "Група дебафів"
L["Buffs Group: Defensive Cooldowns"] = "Група бафів: Захисні відновлення"

-- general statuses
L["name"] = "назва"
L["mana"] = "мана"
L["alpha"] = "прозорість"
L["border"] = "рамка"
L["heals"] = "зцілення"
L["health"] = "здоров'я"
L["charmed"] = "зачарований"
L["afk"] = "афк"
L["death"] = "труп"
L["classcolor"] = "колір-класу"
L["feign-death"] = "прикидається"
L["heals-incoming"] = "вхідне-зцілення"
L["health-current"] = "здоров'я-поточне"
L["health-deficit"] = "нестача-здоров'я"
L["health-low"] = "мало-здоров'я"
L["health-opacity"] = "прозорість-здоров'я"
L["lowmana"] = "мало-мани"
L["offline"] = "поза-мережею"
L["raid-icon-player"] = "рейд-іконка-гравця"
L["raid-icon-target"] = "рейд-іконка-цілі"
L["range"] = "радіус"
L["ready-check"] = "перевірка-готовності"
L["role"] = "роль"
L["target"] = "ціль"
L["threat"] = "загроза"
L["vehicle"] = "транспорт"
L["voice"] = "голос"
L["pvp"] = "pvp"

L["Curse"] = "Прокляття"
L["Poison"] = "Отрута"
L["Disease"] = "Хвороба"
L["Magic"] = "Магія"

L["raid-debuffs"] = "рейд-дебафи"

-- shaman
L["EarthShield"] = "Щит Землі"
L["Earthliving"] = "Земножиття"
L["Riptide"] = "Приплив"

-- Druid
L["Rejuvenation"] = "Омолодження"
L["Lifebloom"] = "Життєцвіт"
L["Regrowth"] = "Відновлення"
L["WildGrowth"] = "Дикий ріст"

-- paladin
L["BeaconOfLight"] = "Промінь Світла"
L["FlashOfLight"] = "Спалах Світла"
L["DivineShield"] = "Божественний щит"
L["DivineProtection"] = "Божественний захист"
L["HandOfProtection"] = "Длань захисту"
L["HandOfSalvation"] = "Длань спасіння"
L["Forbearance"] = "Стриманість"

-- priest
L["Grace"] = "Милість"
L["DivineAegis"] = "Божественний егіс"
L["InnerFire"] = "Внутрішній вогонь"
L["PrayerOfMending"] = "Молитва зцілення"
L["PowerWordShield"] = "Слово сили: Щит"
L["Renew"] = "Оновлення"
L["WeakenedSoul"] = "Ослаблена душа"
L["SpiritOfRedemption"] = "Дух спокути"

-- mage
L["FocusMagic"] = "Магічна концентрація"
L["IceArmor"] = "Крижаний обладунок"
L["IceBarrier"] = "Крижана перепона"

-- rogue
L["Evasion"] = "Ухилення"

-- warlock
L["ShadowWard"] = "Захист від тіней"
L["SoulLink"] = "Зв'язок душ"
L["DemonArmor"] = "Демонічний обладунок"
L["FelArmor"] = "Обладунок Скверни"

-- warrior
L["Vigilance"] = "Пильність"
L["BattleShout"] = "Бойовий крик"
L["CommandingShout"] = "Наказовий крик"
L["ShieldWall"] = "Глуха оборона"
L["LastStand"] = "Останній рубіж"

-- class color, creature color, friend color status
L["%s Color"] = "%s колір"
L["Color Charmed Unit"] = "Колір зачарованих юнітів"
L["Color Units that are charmed."] = "Колір для юнітів, що перебувають під чарами/контролем."
L["Unit Colors"] = "Кольори юнітів"
L["Charmed unit Color"] = "Колір зачарованих юнітів"
L["Default unit Color"] = "Колір юнітів за замовчуванням"
L["Default pet Color"] = "Колір петів за замовчуванням"

L["DEATHKNIGHT"] = "Лицар смерті"
L["DRUID"] = "Друїд"
L["HUNTER"] = "Мисливець"
L["MAGE"] = "Маг"
L["PALADIN"] = "Паладин"
L["PRIEST"] = "Жрець"
L["ROGUE"] = "Розбійник"
L["SHAMAN"] = "Шаман"
L["WARLOCK"] = "Чорнокнижник"
L["WARRIOR"] = "Воїн"
L["Beast"] = "Звір"
L["Demon"] = "Демон"
L["Humanoid"] = "Гуманоїд"
L["Elemental"] = "Елементаль"

L["Show dead as having Full Health"] = "Показувати мертвого як такого, що має повне здоров'я"

-- range status
L["Range"] = "Відстань"
L["%d yards"] = "%d ярдів"
L["Range in yards beyond which the status will be lost."] = "Відстань у ярдах, за межами якої статус буде втрачено."
L["Default alpha"] = "Прозорість за замовчуванням"
L["Default alpha value when units are way out of range."] = "Значення прозорості за замовчуванням, коли юніти дуже далеко поза радіусом."
L["Update rate"] = "Частота оновлення"

-- ready-check status
L["Delay"] = "Затримка"
L["Set the delay until ready check results are cleared."] = "Встановити затримку перед очищенням результатів перевірки готовності."
L["Waiting color"] = "Колір очікування"
L["Color for Waiting."] = "Колір для стану очікування."
L["Ready color"] = "Колір готовності"
L["Color for Ready."] = "Колір для стану готовності."
L["Not Ready color"] = "Колір неготовності"
L["Color for Not Ready."] = "Колір для стану неготовності."
L["AFK color"] = "Колір AFK"
L["Color for AFK."] = "Колір для стану відсутності."

-- heals-incoming status
L["Include player heals"] = "Включати зцілення гравця"
L["Display status for the player's heals."] = "Показувати статус зцілень гравця"
L["Minimum value"] = "Мінімальне значення"
L["Incoming heals below the specified value will not be shown."] = "Вхідні зцілення нижче вказаного значення не будуть показані"
L["Heal filter"] = "Фільтр зцілення"
L["Show incoming heals for the selected heal types."] = "Показує вхідні зцілення для вибраних типів."
L["Direct heals"] = "Прямі зцілення"
L["Include direct heals."] = "Включити прямі зцілення."
L["Channeled heals"] = "Канальні зцілення"
L["Include channeled heals."] = "Включити канальні зцілення."
L["HoT heals"] = "Зцілення з часом"
L["Include heal over time effects."] = "Включити ефекти зцілення з часом (HoT)."

--target status
L["Your Target"] = "Ваша ціль"

--threat status
L["Not Tanking"] = "Не танкує"
L["Higher threat than tank."] = "Загроза вища, ніж у танка."
L["Insecurely Tanking"] = "Ненадійне танкування"
L["Tanking without having highest threat."] = "Танкування без найвищого рівня загрози."
L["Securely Tanking"] = "Надійне танкування"
L["Tanking with highest threat."] = "Танкування з найвищим рівнем загрози."

-- voice status
L["Voice Chat"] = "Голосовий чат"

-- raid debuffs
L["General"] = "Основні"
L["Advanced"] = "Додаткові"
L["Enabled raid debuffs modules"] = "Увімкнені модулі рейд-дебафів"
L["Enabled"] = "Увімкнено"
L["Enable All"] = "Увімкнути все"
L["Disable All"] = "Вимкнути все"
L["Copy to Debuffs"] = "Копіювати в дебафи"
L["Select module"] = "Виберіть модуль"
L["Select instance"] = "Виберіть інстанс"
L["The Lich King"] = "WotLK"
L["The Burning Crusade"] = "BC"
L["New raid debuff"] = "Новий рейд-дебаф"
L["Type the SpellId of the new raid debuff"] = "Вкажіть SpellId нового рейд-дебафа"
L["Create raid debuff"] = "Створити рейд-дебаф"
L["Delete raid debuff"] = "Видалити рейд-дебаф"

L["Dead Units"] = "Мертві юніти"

-- shields status
L["shields"] = "щити"
L["Maximum shield amount"] = "Максимальний обсяг щитів"
L["Normal"] = "Нормальний"
L["Medium"] = "Середній"
L["Low"] = "Низький"
L["Normal shield color"] = "Нормальний колір щита"
L["Medium shield color"] = "Колір середнього поглинання щита"
L["Low shield color"] = "Низький колір щита"
L["Low shield threshold"] = "Низький поріг щита"
L["The value below which a shield is considered low."] = "Значення, нижче якого щит вважається низьким."
L["Medium shield threshold"] = "Середній поріг щита"
L["The value below which a shield is considered medium."] = "Значення, нижче якого щит вважається середнім."

-- Import/export profiles module
L["Import/export options"] = "Налаштування імпорту/експорту"
L["Import profile"] = "Імпорт профілю"
L["Export profile"] = "Експорт профілю"
L["Network sharing"] = "<Network sharing>"
L["Accept profiles from other players"] = "Приймати профілі від інших гравців"
L["Type player name"] = "Вкажіть ім'я гравця"
L["Send current profile"] = "Надіслати поточний профіль"
L["Profile import/export"] = "Імпорт/експорт профілю"
L["Paste here a profile in text format"] = "Вставте сюди профіль у текстовому форматі"
L["Press CTRL-V to paste a Grid2 configuration text"] = "Натисніть CTRL-V, щоб вставити текст налаштувань Grid2"
L["This is your current profile in text format"] = "Це ваш поточний профіль у текстовому форматі"
L["Press CTRL-C to copy the configuration to your clipboard"] = "Натисніть CTRL-C, щоб скопіювати налаштування в буфер обміну"
L["Data size: %.1fKB"] = "Розмір даних: %.1fКБ"
L["\"%s\" has sent you a profile configuration. Do you want to activate received profile ?"] = "\"%s\" надіслав(ла) вам профіль налаштувань. Хочете активувати отриманий профіль?"
