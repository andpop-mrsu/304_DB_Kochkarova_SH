-- ============================================================
-- Лабораторная работа 5. Добавление новых данных.
-- Файл: data_add.sql
--
-- ⚠️ ВАЖНО: замените ФИО и e-mail в блоке 1 на РЕАЛЬНЫЕ данные
--    себя и четырёх соседей по списку группы перед сдачей!
-- ============================================================
PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

-- ============================================================
-- 1. ПЯТЬ НОВЫХ ПОЛЬЗОВАТЕЛЕЙ: я + четыре ближайших соседа.
--    reg_date НЕ указываем — сработает DEFAULT (datetime('now')),
--    то есть дата регистрации по системному времени.
-- ============================================================
INSERT INTO users (surname, name, gender, email) VALUES
    ('Смирнов',  'Алексей',  'м', 'smirnov.alexey@example.com'),
    ('Волкова',  'Екатерина','ж', 'volkova.ekaterina@example.com'),
    ('Морозов',  'Дмитрий',  'м', 'morozov.dmitry@example.com'),
    ('Новикова', 'Ольга',    'ж', 'novikova.olga@example.com'),
    ('Соколов',  'Павел',    'м', 'sokolov.pavel@example.com');

-- ============================================================
-- 2. ТРИ НОВЫХ ФИЛЬМА РАЗНЫХ ЖАНРОВ.
--    INSERT OR IGNORE — страховка, если жанр уже существует.
--    Идентификатор жанра не хардкодится — ищется по имени.
-- ============================================================
INSERT OR IGNORE INTO genres (name) VALUES ('драма');
INSERT OR IGNORE INTO genres (name) VALUES ('фантастика');
INSERT OR IGNORE INTO genres (name) VALUES ('боевик');

INSERT INTO movies (title, year, genre_id)
    SELECT 'Оппенгеймер', 2023, id FROM genres WHERE name = 'драма';

INSERT INTO movies (title, year, genre_id)
    SELECT 'Аватар: Путь воды', 2022, id FROM genres WHERE name = 'фантастика';

INSERT INTO movies (title, year, genre_id)
    SELECT 'Топ Ган: Мэверик', 2022, id FROM genres WHERE name = 'боевик';

-- ============================================================
-- 3. ТРИ НОВЫХ ОТЗЫВА ОТ СЕБЯ о добавленных фильмах.
--    Пользователь ищется по e-mail, фильм — по названию.
--    Запросы не зависят от количества и id существующих записей.
-- ============================================================
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 5,
           'Мощное кино, Нолан снова на высоте. Рекомендую!'
    FROM users u, movies m
    WHERE u.email = 'smirnov.alexey@example.com'
      AND m.title = 'Оппенгеймер';

INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 4,
           'Зрелищно, визуально потрясающе, но сюжет предсказуем.'
    FROM users u, movies m
    WHERE u.email = 'smirnov.alexey@example.com'
      AND m.title = 'Аватар: Путь воды';

INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 5,
           'Динамичный боевик, смотрится на одном дыхании.'
    FROM users u, movies m
    WHERE u.email = 'smirnov.alexey@example.com'
      AND m.title = 'Топ Ган: Мэверик';

COMMIT;