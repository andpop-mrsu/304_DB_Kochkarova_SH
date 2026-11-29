-- ============================================================
-- Лабораторная работа 5. Нормализация БД до 3НФ.
-- Файл: db_init.sql
-- Скрипт создаёт схему и заполняет её исходными данными.
-- ============================================================
PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

-- Удаляем таблицы в порядке зависимостей (сначала дочерние)
DROP TABLE IF EXISTS reviews;
DROP TABLE IF EXISTS movies;
DROP TABLE IF EXISTS genres;
DROP TABLE IF EXISTS users;

-- ============================================================
-- Таблица: users (пользователи)
-- ============================================================
CREATE TABLE users (
    id        INTEGER PRIMARY KEY,
    surname   TEXT    NOT NULL,
    name      TEXT    NOT NULL,
    gender    TEXT    NOT NULL CHECK (gender IN ('м', 'ж')),
    email     TEXT    NOT NULL UNIQUE COLLATE NOCASE,
    reg_date  TEXT    NOT NULL DEFAULT (datetime('now'))
);

-- ============================================================
-- Таблица-справочник: genres (жанры)
-- ============================================================
CREATE TABLE genres (
    id    INTEGER PRIMARY KEY,
    name  TEXT    NOT NULL UNIQUE
);

-- ============================================================
-- Таблица: movies (фильмы)
-- ============================================================
CREATE TABLE movies (
    id        INTEGER PRIMARY KEY,
    title     TEXT    NOT NULL,
    year      INTEGER NOT NULL CHECK (year BETWEEN 1895 AND 2100),
    genre_id  INTEGER NOT NULL REFERENCES genres(id) ON DELETE RESTRICT
);

-- ============================================================
-- Таблица: reviews (отзывы)
-- ============================================================
CREATE TABLE reviews (
    id        INTEGER PRIMARY KEY,
    user_id   INTEGER NOT NULL REFERENCES users(id)  ON DELETE CASCADE,
    movie_id  INTEGER NOT NULL REFERENCES movies(id) ON DELETE RESTRICT,
    rating    INTEGER NOT NULL CHECK (rating BETWEEN 0 AND 5),
    text      TEXT,
    rev_date  TEXT    NOT NULL DEFAULT (datetime('now')),
    UNIQUE (user_id, movie_id)
);

-- ============================================================
-- Индексы для ускорения поиска
-- ============================================================
CREATE INDEX idx_users_surname ON users(surname);
CREATE INDEX idx_movies_title  ON movies(title);
CREATE INDEX idx_movies_year   ON movies(year);

-- ============================================================
-- Заполнение исходными данными
-- ============================================================
INSERT INTO genres (name) VALUES
    ('драма'),
    ('комедия'),
    ('фантастика'),
    ('боевик'),
    ('мультфильм'),
    ('ужасы'),
    ('триллер'),
    ('документальный');

INSERT INTO users (surname, name, gender, email, reg_date) VALUES
    ('Иванов',    'Иван',    'м', 'ivanov@example.com',    '2023-01-15 10:30:00'),
    ('Петрова',   'Анна',    'ж', 'petrova@example.com',   '2023-02-03 14:05:12'),
    ('Сидоров',   'Пётр',    'м', 'sidorov@example.com',   '2023-03-21 09:47:33'),
    ('Кузнецова', 'Мария',   'ж', 'kuznetsova@example.com','2023-04-08 18:20:45'),
    ('Смирнов',   'Алексей', 'м', 'smirnov@example.com',   '2023-05-17 12:00:00'),
    ('Волкова',   'Ольга',   'ж', 'volkova@example.com',   '2023-06-29 21:15:08'),
    ('Морозов',   'Дмитрий', 'м', 'morozov@example.com',   '2023-07-11 08:44:19'),
    ('Федорова',  'Елена',   'ж', 'fedorova@example.com',  '2023-08-25 16:38:52'),
    ('Николаев',  'Сергей',  'м', 'nikolaev@example.com',  '2023-09-14 11:11:11'),
    ('Козлова',   'Татьяна', 'ж', 'kozlova@example.com',   '2023-10-06 19:55:40');

INSERT INTO movies (title, year, genre_id)
    SELECT 'Титаник',        1997, id FROM genres WHERE name = 'драма';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Джентльмены',    2019, id FROM genres WHERE name = 'боевик';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Интерстеллар',   2014, id FROM genres WHERE name = 'фантастика';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Королёк',        2014, id FROM genres WHERE name = 'комедия';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Головоломка',    2015, id FROM genres WHERE name = 'мультфильм';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Оно',            2017, id FROM genres WHERE name = 'ужасы';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Дюна',           2021, id FROM genres WHERE name = 'фантастика';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Молчание ягнят', 1991, id FROM genres WHERE name = 'триллер';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Планета Земля',  2006, id FROM genres WHERE name = 'документальный';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Джон Уик',       2014, id FROM genres WHERE name = 'боевик';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Зелёная книга',  2018, id FROM genres WHERE name = 'драма';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Матрица',        1999, id FROM genres WHERE name = 'фантастика';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Один дома',      1990, id FROM genres WHERE name = 'комедия';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Шрек',           2001, id FROM genres WHERE name = 'мультфильм';
INSERT INTO movies (title, year, genre_id)
    SELECT 'Прибытие',       2016, id FROM genres WHERE name = 'фантастика';

INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 5, 'Великолепный фильм, смотрел не отрываясь!'
    FROM users u, movies m
    WHERE u.email = 'ivanov@example.com' AND m.title = 'Титаник';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 4, 'Хороший фильм, местами затянут.'
    FROM users u, movies m
    WHERE u.email = 'petrova@example.com' AND m.title = 'Титаник';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 5, 'Стильно и динамично.'
    FROM users u, movies m
    WHERE u.email = 'sidorov@example.com' AND m.title = 'Джентльмены';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 5, 'Наука, от которой мурашки.'
    FROM users u, movies m
    WHERE u.email = 'kuznetsova@example.com' AND m.title = 'Интерстеллар';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 4, 'Лёгкая и смешная комедия.'
    FROM users u, movies m
    WHERE u.email = 'smirnov@example.com' AND m.title = 'Королёк';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 5, 'Обожаю этот мультфильм!'
    FROM users u, movies m
    WHERE u.email = 'volkova@example.com' AND m.title = 'Головоломка';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 3, 'Страшно, но предсказуемо.'
    FROM users u, movies m
    WHERE u.email = 'morozov@example.com' AND m.title = 'Оно';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 5, 'Шедевр научной фантастики.'
    FROM users u, movies m
    WHERE u.email = 'fedorova@example.com' AND m.title = 'Дюна';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 4, 'Напряжение не отпускает до конца.'
    FROM users u, movies m
    WHERE u.email = 'nikolaev@example.com' AND m.title = 'Молчание ягнят';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 5, 'Смотреть обязательно!'
    FROM users u, movies m
    WHERE u.email = 'kozlova@example.com' AND m.title = 'Планета Земля';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 4, 'Динамично, хоть и без сюрпризов.'
    FROM users u, movies m
    WHERE u.email = 'ivanov@example.com' AND m.title = 'Джон Уик';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 5, 'Просто веришь каждому кадру.'
    FROM users u, movies m
    WHERE u.email = 'petrova@example.com' AND m.title = 'Зелёная книга';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 5, 'Классика, актуальна и сегодня.'
    FROM users u, movies m
    WHERE u.email = 'sidorov@example.com' AND m.title = 'Матрица';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 4, 'Смотрел всей семьёй, отличное кино.'
    FROM users u, movies m
    WHERE u.email = 'kuznetsova@example.com' AND m.title = 'Один дома';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 5, 'Весёлый и добрый мультфильм.'
    FROM users u, movies m
    WHERE u.email = 'smirnov@example.com' AND m.title = 'Шрек';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 4, 'Умное кино с неожиданным финалом.'
    FROM users u, movies m
    WHERE u.email = 'volkova@example.com' AND m.title = 'Прибытие';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 3, 'Средненько, но на разок сойдёт.'
    FROM users u, movies m
    WHERE u.email = 'morozov@example.com' AND m.title = 'Джентльмены';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 5, 'Один из лучших фильмов в жанре.'
    FROM users u, movies m
    WHERE u.email = 'fedorova@example.com' AND m.title = 'Джон Уик';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 4, 'Красивая картинка и хороший сюжет.'
    FROM users u, movies m
    WHERE u.email = 'nikolaev@example.com' AND m.title = 'Зелёная книга';
INSERT INTO reviews (user_id, movie_id, rating, text)
    SELECT u.id, m.id, 5, 'Пересматривал несколько раз.'
    FROM users u, movies m
    WHERE u.email = 'kozlova@example.com' AND m.title = 'Матрица';

COMMIT;