-- ============================================================
-- Лабораторная работа 6. База данных SQLite для приложения
-- «Станция технического обслуживания автомобилей (СТО)»
-- Файл: db_init.sql
-- ============================================================
-- Автоматизируемые задачи (по спецификации):
--   * кадровый учёт работников (мастеров);
--   * справочник услуг (название, продолжительность, цена) по категориям
--     автомобилей;
--   * предварительная запись на работы к мастеру с учётом его занятости
--     и специализации;
--   * учёт фактически выполненных работ мастерами;
--   * расчёт зарплаты за произвольный отрезок времени в процентах от
--     выручки мастера (процент у каждого индивидуальный);
--   * статистические отчёты.
--
-- Сохранность данных при увольнении: увольнение фиксируется полем
-- fire_date (NULL = работает). Удалить мастера, у которого есть записи
-- или выполненные работы, нельзя (RESTRICT во всех внешних ключах),
-- поэтому история работ остаётся в базе навсегда.
-- ============================================================

PRAGMA foreign_keys = ON;

BEGIN TRANSACTION;

-- ============================================================
-- 1. КАДРОВЫЙ УЧЁТ
-- ============================================================

-- Мастера СТО. Увольнение не удаляет строку: fire_date заполняется,
-- и все данные о работе мастера остаются в базе.
CREATE TABLE employees (
    employee_id     INTEGER PRIMARY KEY,             -- код мастера
    full_name       TEXT    NOT NULL,                -- ФИО
    phone           TEXT,                            -- контактный телефон
    hire_date       TEXT    NOT NULL,                -- дата приёма на работу
    fire_date       TEXT,                            -- дата увольнения (NULL = работает)
    salary_percent  REAL    NOT NULL DEFAULT 30.0    -- индивидуальный процент от выручки
                    CHECK (salary_percent > 0 AND salary_percent <= 100),
    CHECK (fire_date IS NULL OR fire_date >= hire_date)
);

-- Индивидуальный график работы каждого мастера по дням недели
-- (day_of_week: 1 = понедельник ... 7 = воскресенье).
CREATE TABLE work_schedules (
    employee_id  INTEGER NOT NULL,
    day_of_week  INTEGER NOT NULL
                 CHECK (day_of_week BETWEEN 1 AND 7),
    start_time   TEXT    NOT NULL,                  -- начало смены 'HH:MM'
    end_time     TEXT    NOT NULL,                  -- конец смены  'HH:MM'
    PRIMARY KEY (employee_id, day_of_week),
    CHECK (start_time < end_time),
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- ============================================================
-- 2. СПРАВОЧНИК УСЛУГ ПО КАТЕГОРИЯМ АВТОМОБИЛЕЙ
-- ============================================================

CREATE TABLE car_categories (
    category_id INTEGER PRIMARY KEY,
    name        TEXT NOT NULL UNIQUE               -- «легковые», «кроссоверы»...
);

-- Услуга: название, продолжительность, цена, привязка к категории.
CREATE TABLE services (
    service_id        INTEGER PRIMARY KEY,
    category_id       INTEGER NOT NULL,
    name              TEXT    NOT NULL,
    duration_minutes  INTEGER NOT NULL CHECK (duration_minutes > 0),
    price             REAL    NOT NULL CHECK (price >= 0),
    UNIQUE (category_id, name),                    -- в категории нет дублей
    FOREIGN KEY (category_id) REFERENCES car_categories(category_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- ============================================================
-- 3. СПЕЦИАЛИЗАЦИЯ МАСТЕРОВ (какие услуги выполняет мастер)
-- ============================================================

CREATE TABLE master_services (
    employee_id INTEGER NOT NULL,
    service_id  INTEGER NOT NULL,
    PRIMARY KEY (employee_id, service_id),
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (service_id)  REFERENCES services(service_id)
        ON UPDATE CASCADE ON DELETE CASCADE
);

-- ============================================================
-- 4. КЛИЕНТЫ И АВТОМОБИЛИ
-- ============================================================

CREATE TABLE clients (
    client_id INTEGER PRIMARY KEY,
    full_name TEXT NOT NULL,
    phone     TEXT
);

CREATE TABLE cars (
    car_id        INTEGER PRIMARY KEY,
    client_id     INTEGER NOT NULL,
    category_id   INTEGER NOT NULL,
    model         TEXT    NOT NULL,                 -- марка/модель автомобиля
    license_plate TEXT    NOT NULL UNIQUE,          -- гос. номер
    FOREIGN KEY (client_id)   REFERENCES clients(client_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (category_id) REFERENCES car_categories(category_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

-- ============================================================
-- 5. ПРЕДВАРИТЕЛЬНАЯ ЗАПИСЬ НА РАБОТЫ
-- ============================================================
-- Занятость мастера контролируется не только уникальным индексом
-- (employee_id, appointment_datetime), но и триггерами: проверяется
-- пересечение интервалов [начало, начало + длительность услуги),
-- график работы мастера и его специализация. Уникальный индекс нужен
-- как «страховка» на случай одновременной вставки двух строк.

CREATE TABLE appointments (
    appointment_id       INTEGER PRIMARY KEY,
    car_id               INTEGER NOT NULL,
    employee_id          INTEGER NOT NULL,
    service_id           INTEGER NOT NULL,
    appointment_datetime TEXT NOT NULL,           -- 'YYYY-MM-DD HH:MM'
    status               TEXT NOT NULL DEFAULT 'записан'
                         CHECK (status IN ('записан', 'выполнен', 'отменён')),
    created_at           TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    FOREIGN KEY (car_id)      REFERENCES cars(car_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    FOREIGN KEY (service_id)  REFERENCES services(service_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE UNIQUE INDEX idx_appt_employee_datetime
    ON appointments(employee_id, appointment_datetime);

-- ============================================================
-- 6. УЧЁТ ФАКТИЧЕСКИ ВЫПОЛНЕННЫХ РАБОТ
-- ============================================================
-- Все детали работы (кто, что, по какому автомобилю) однозначно
-- восстанавливаются через appointment_id, поэтому дублировать их в
-- completed_works не нужно — это защищает от рассинхронизации данных.
-- UNIQUE(appointment_id) гарантирует: по одной записи не более одной
-- строки о выполненной работе.

CREATE TABLE completed_works (
    work_id        INTEGER PRIMARY KEY,
    appointment_id INTEGER NOT NULL UNIQUE,
    work_date      TEXT NOT NULL,                 -- дата выполнения
    price          REAL NOT NULL CHECK (price >= 0),  -- цена на момент работы
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE INDEX idx_services_category   ON services(category_id);
CREATE INDEX idx_cars_client         ON cars(client_id);
CREATE INDEX idx_cars_category       ON cars(category_id);
CREATE INDEX idx_appt_car            ON appointments(car_id);
CREATE INDEX idx_appt_employee       ON appointments(employee_id);
CREATE INDEX idx_appt_service        ON appointments(service_id);
CREATE INDEX idx_appt_datetime       ON appointments(appointment_datetime);
CREATE INDEX idx_works_appointment   ON completed_works(appointment_id);
CREATE INDEX idx_works_date          ON completed_works(work_date);

-- ============================================================
-- 7. ТРИГГЕРЫ ЦЕЛИОСТНОСТИ (INSERT)
-- ============================================================

-- 7.1. Нельзя записаться к уволенному мастеру или до его приёма на работу
CREATE TRIGGER trg_appointment_fired_ins
BEFORE INSERT ON appointments
FOR EACH ROW
WHEN EXISTS (
    SELECT 1 FROM employees e
    WHERE e.employee_id = NEW.employee_id
      AND (
            date(NEW.appointment_datetime) < e.hire_date
         OR (e.fire_date IS NOT NULL
             AND date(NEW.appointment_datetime) > e.fire_date)
      )
)
BEGIN
    SELECT RAISE(ABORT, 'Дата записи вне периода работы мастера');
END;

-- 7.2. Категория услуги обязана совпадать с категорией автомобиля
CREATE TRIGGER trg_appointment_category_ins
BEFORE INSERT ON appointments
FOR EACH ROW
WHEN EXISTS (
    SELECT 1
    FROM cars c
    JOIN services s ON s.service_id = NEW.service_id
    WHERE c.car_id = NEW.car_id
      AND c.category_id <> s.category_id
)
BEGIN
    SELECT RAISE(ABORT, 'Категория услуги не совпадает с категорией автомобиля');
END;

-- 7.3. Мастер обязан уметь выполнять услугу (специализация)
CREATE TRIGGER trg_appointment_specialization_ins
BEFORE INSERT ON appointments
FOR EACH ROW
WHEN NOT EXISTS (
    SELECT 1 FROM master_services ms
    WHERE ms.employee_id = NEW.employee_id
      AND ms.service_id  = NEW.service_id
)
BEGIN
    SELECT RAISE(ABORT, 'Мастер не выполняет данную услугу');
END;

-- 7.4. Время записи должно попадать в график работы мастера,
--      причём вместе с длительностью услуги (успеть до конца смены)
CREATE TRIGGER trg_appointment_schedule_ins
BEFORE INSERT ON appointments
FOR EACH ROW
WHEN NOT EXISTS (
    SELECT 1
    FROM work_schedules ws
    WHERE ws.employee_id = NEW.employee_id
      AND ws.day_of_week =
            (CAST(strftime('%w', NEW.appointment_datetime) AS INTEGER) + 6) % 7 + 1
      AND time(NEW.appointment_datetime) >= ws.start_time
      AND time(NEW.appointment_datetime, '+' ||
              (SELECT s.duration_minutes FROM services s
               WHERE s.service_id = NEW.service_id) || ' minutes')
              <= ws.end_time
)
BEGIN
    SELECT RAISE(ABORT, 'Время записи не входит в график работы мастера');
END;

-- 7.5. Запрет пересечения записей по времени с учётом длительности:
--      новая запись [NEW.start, NEW.start + длительность) не должна
--      пересекаться ни с одной активной (не отменённой) записью мастера
--      в тот же день. Классическое условие пересечения интервалов:
--      a.start < NEW.end AND NEW.start < a.end
CREATE TRIGGER trg_appointment_overlap_ins
BEFORE INSERT ON appointments
FOR EACH ROW
WHEN EXISTS (
    SELECT 1
    FROM appointments a
    JOIN services s ON s.service_id = a.service_id
    WHERE a.employee_id = NEW.employee_id
      AND a.status <> 'отменён'
      AND date(a.appointment_datetime) = date(NEW.appointment_datetime)
      AND time(a.appointment_datetime) < time(NEW.appointment_datetime, '+' ||
              (SELECT s2.duration_minutes FROM services s2
               WHERE s2.service_id = NEW.service_id) || ' minutes')
      AND time(NEW.appointment_datetime) < time(a.appointment_datetime, '+' ||
              s.duration_minutes || ' minutes')
)
BEGIN
    SELECT RAISE(ABORT, 'Мастер занят в это время (пересечение с другой записью)');
END;

-- ============================================================
-- 8. ТРИГГЕРЫ ЦЕЛИОСТНОСТИ (UPDATE)
-- ============================================================
-- Перенос записи (время, мастер, услуга, автомобиль) проверяется так же
-- строго, как и вставка. Проверка срабатывает только при изменении
-- затрагиваемых полей, чтобы не блокировать, например, смену статуса.

-- 8.1. Переназначение записи уволенному мастеру запрещено
CREATE TRIGGER trg_appointment_fired_upd
BEFORE UPDATE ON appointments
FOR EACH ROW
WHEN (NEW.employee_id <> OLD.employee_id
   OR NEW.appointment_datetime <> OLD.appointment_datetime)
 AND EXISTS (
    SELECT 1 FROM employees e
    WHERE e.employee_id = NEW.employee_id
      AND (
            date(NEW.appointment_datetime) < e.hire_date
         OR (e.fire_date IS NOT NULL
             AND date(NEW.appointment_datetime) > e.fire_date)
      )
)
BEGIN
    SELECT RAISE(ABORT, 'Дата записи вне периода работы мастера');
END;

-- 8.2. Категория услуги при переносе/смене автомобиля/услуги
CREATE TRIGGER trg_appointment_category_upd
BEFORE UPDATE ON appointments
FOR EACH ROW
WHEN (NEW.car_id <> OLD.car_id OR NEW.service_id <> OLD.service_id)
 AND EXISTS (
    SELECT 1
    FROM cars c
    JOIN services s ON s.service_id = NEW.service_id
    WHERE c.car_id = NEW.car_id
      AND c.category_id <> s.category_id
)
BEGIN
    SELECT RAISE(ABORT, 'Категория услуги не совпадает с категорией автомобиля');
END;

-- 8.3. Специализация при смене мастера/услуги
CREATE TRIGGER trg_appointment_specialization_upd
BEFORE UPDATE ON appointments
FOR EACH ROW
WHEN (NEW.employee_id <> OLD.employee_id OR NEW.service_id <> OLD.service_id)
 AND NOT EXISTS (
    SELECT 1 FROM master_services ms
    WHERE ms.employee_id = NEW.employee_id
      AND ms.service_id  = NEW.service_id
)
BEGIN
    SELECT RAISE(ABORT, 'Мастер не выполняет данную услугу');
END;

-- 8.4. График работы мастера при переносе времени/смене мастера/услуги
CREATE TRIGGER trg_appointment_schedule_upd
BEFORE UPDATE ON appointments
FOR EACH ROW
WHEN (NEW.employee_id <> OLD.employee_id
   OR NEW.service_id  <> OLD.service_id
   OR NEW.appointment_datetime <> OLD.appointment_datetime)
 AND NOT EXISTS (
    SELECT 1
    FROM work_schedules ws
    WHERE ws.employee_id = NEW.employee_id
      AND ws.day_of_week =
            (CAST(strftime('%w', NEW.appointment_datetime) AS INTEGER) + 6) % 7 + 1
      AND time(NEW.appointment_datetime) >= ws.start_time
      AND time(NEW.appointment_datetime, '+' ||
              (SELECT s.duration_minutes FROM services s
               WHERE s.service_id = NEW.service_id) || ' minutes')
              <= ws.end_time
)
BEGIN
    SELECT RAISE(ABORT, 'Время записи не входит в график работы мастера');
END;

-- 8.5. Пересечение занятости при переносе (сама запись исключается;
--      отменённые записи слот не занимают)
CREATE TRIGGER trg_appointment_overlap_upd
BEFORE UPDATE ON appointments
FOR EACH ROW
WHEN (NEW.employee_id <> OLD.employee_id
   OR NEW.service_id  <> OLD.service_id
   OR NEW.appointment_datetime <> OLD.appointment_datetime)
 AND NEW.status <> 'отменён'
 AND EXISTS (
    SELECT 1
    FROM appointments a
    JOIN services s ON s.service_id = a.service_id
    WHERE a.employee_id = NEW.employee_id
      AND a.appointment_id <> NEW.appointment_id
      AND a.status <> 'отменён'
      AND date(a.appointment_datetime) = date(NEW.appointment_datetime)
      AND time(a.appointment_datetime) < time(NEW.appointment_datetime, '+' ||
              (SELECT s2.duration_minutes FROM services s2
               WHERE s2.service_id = NEW.service_id) || ' minutes')
      AND time(NEW.appointment_datetime) < time(a.appointment_datetime, '+' ||
              s.duration_minutes || ' minutes')
)
BEGIN
    SELECT RAISE(ABORT, 'Мастер занят в это время (пересечение с другой записью)');
END;

-- 8.6. Выполненную работу нельзя «развыполнить»: если по записи уже
--      есть строка в completed_works, статус менять нельзя
CREATE TRIGGER trg_appointment_status_back
BEFORE UPDATE OF status ON appointments
FOR EACH ROW
WHEN OLD.status = 'выполнен'
 AND NEW.status <> 'выполнен'
 AND EXISTS (
    SELECT 1 FROM completed_works w
    WHERE w.appointment_id = OLD.appointment_id
)
BEGIN
    SELECT RAISE(ABORT, 'По выполненной работе уже начислена зарплата: статус менять нельзя');
END;

-- 8.7. Фиксировать работу можно только по записи со статусом «выполнен»,
--      а дата работы не может выходить за период работы мастера
CREATE TRIGGER trg_work_status
BEFORE INSERT ON completed_works
FOR EACH ROW
WHEN (SELECT a.status FROM appointments a
      WHERE a.appointment_id = NEW.appointment_id) <> 'выполнен'
BEGIN
    SELECT RAISE(ABORT, 'Работу можно фиксировать только по выполненной записи');
END;

CREATE TRIGGER trg_work_date_bounds
BEFORE INSERT ON completed_works
FOR EACH ROW
WHEN EXISTS (
    SELECT 1
    FROM appointments a
    JOIN employees e ON e.employee_id = a.employee_id
    WHERE a.appointment_id = NEW.appointment_id
      AND (
            NEW.work_date < e.hire_date
         OR (e.fire_date IS NOT NULL AND NEW.work_date > e.fire_date)
      )
)
BEGIN
    SELECT RAISE(ABORT, 'Дата работы вне периода работы мастера');
END;

-- ============================================================
-- 9. ПРЕДСТАВЛЕНИЯ ДЛЯ РАСЧЁТОВ И ОТЧЁТОВ
-- ============================================================

-- Зарплата по каждой фактически выполненной работе:
-- выручка за работу * индивидуальный процент мастера.
CREATE VIEW v_works_salary AS
SELECT
    e.employee_id,
    e.full_name,
    w.work_date,
    s.name  AS service_name,
    w.price AS revenue,
    ROUND(w.price * e.salary_percent / 100.0, 2) AS salary
FROM completed_works w
JOIN appointments a ON a.appointment_id = w.appointment_id
JOIN employees e    ON e.employee_id    = a.employee_id
JOIN services s     ON s.service_id     = a.service_id;

-- Зарплата мастеров помесячно. Для произвольного отрезка времени
-- фильтруйте по work_date: WHERE work_date BETWEEN 'начало' AND 'конец'
-- (пример запроса приведён в конце файла).
CREATE VIEW v_master_salary_monthly AS
SELECT
    e.employee_id,
    e.full_name,
    strftime('%Y-%m', w.work_date)                 AS month,
    SUM(w.price)                                   AS revenue,
    ROUND(SUM(w.price) * e.salary_percent / 100.0, 2) AS salary
FROM completed_works w
JOIN appointments a ON a.appointment_id = w.appointment_id
JOIN employees e    ON e.employee_id    = a.employee_id
GROUP BY e.employee_id, strftime('%Y-%m', w.work_date);

-- Статистика: популярность услуг и выручка по ним
CREATE VIEW v_service_stats AS
SELECT
    s.name                    AS service_name,
    cc.name                   AS category_name,
    COUNT(w.work_id)          AS times_done,
    COALESCE(SUM(w.price), 0) AS revenue
FROM services s
JOIN car_categories cc ON cc.category_id = s.category_id
LEFT JOIN appointments a  ON a.service_id = s.service_id
                        AND a.status = 'выполнен'
LEFT JOIN completed_works w ON w.appointment_id = a.appointment_id
GROUP BY s.service_id;

-- Статистика: загрузка мастеров (все статусы записей)
CREATE VIEW v_master_workload AS
SELECT
    e.employee_id,
    e.full_name,
    COUNT(a.appointment_id)                                  AS total_appointments,
    SUM(CASE WHEN a.status = 'выполнен' THEN 1 ELSE 0 END)   AS done,
    SUM(CASE WHEN a.status = 'записан'  THEN 1 ELSE 0 END)   AS pending,
    SUM(CASE WHEN a.status = 'отменён'  THEN 1 ELSE 0 END)   AS cancelled
FROM employees e
LEFT JOIN appointments a ON a.employee_id = e.employee_id
GROUP BY e.employee_id;

-- Сводка по сотрудникам: работают и УВОЛЕННЫЕ (история сохраняется)
CREATE VIEW v_employees_summary AS
SELECT
    e.employee_id,
    e.full_name,
    CASE WHEN e.fire_date IS NULL THEN 'работает' ELSE 'уволен' END AS status,
    COUNT(w.work_id)             AS works_total,
    COALESCE(SUM(w.price), 0)    AS revenue_total,
    COALESCE(ROUND(SUM(w.price) * e.salary_percent / 100.0, 2), 0) AS salary_total
FROM employees e
LEFT JOIN appointments a    ON a.employee_id = e.employee_id
LEFT JOIN completed_works w ON w.appointment_id = a.appointment_id
GROUP BY e.employee_id;

COMMIT;

-- ============================================================
-- 10. ПРИМЕРЫ ЗАПРОСОВ
-- ============================================================
-- Зарплата каждого мастера за произвольный период:
--   SELECT v.full_name, SUM(v.salary) AS total
--   FROM v_works_salary v
--   WHERE v.work_date BETWEEN '2025-11-01' AND '2025-11-30'
--   GROUP BY v.employee_id;
--
-- Зарплата по месяцам:
--   SELECT * FROM v_master_salary_monthly ORDER BY full_name, month;
--
-- Популярность услуг:
--   SELECT * FROM v_service_stats ORDER BY times_done DESC;
--
-- Все сотрудники, включая уволенных:
--   SELECT * FROM v_employees_summary ORDER BY status, full_name;
-- ============================================================

-- ============================================================
-- ТЕСТОВЫЕ ДАННЫЕ
-- ============================================================

BEGIN TRANSACTION;

-- Мастера (Сидоров уволен 2025-12-31 — для демонстрации сохранности истории)
INSERT INTO employees (employee_id, full_name, phone, hire_date, fire_date, salary_percent) VALUES
(1, 'Иванов Иван Иванович',    '+7 (927) 111-22-33', '2023-05-10', NULL,        30.0),
(2, 'Петров Пётр Петрович',    '+7 (927) 222-33-44', '2022-08-15', NULL,        40.0),
(3, 'Сидоров Сидор Сидорович', '+7 (927) 333-44-55', '2021-03-01', '2025-12-31', 35.0);

-- Графики: Иванов — пн-пт 9:00-18:00; Петров — пн, ср, пт, сб 10:00-19:00;
-- Сидоров — вт, чт 9:00-17:00
INSERT INTO work_schedules (employee_id, day_of_week, start_time, end_time) VALUES
(1, 1, '09:00', '18:00'),
(1, 2, '09:00', '18:00'),
(1, 3, '09:00', '18:00'),
(1, 4, '09:00', '18:00'),
(1, 5, '09:00', '18:00'),
(2, 1, '10:00', '19:00'),
(2, 3, '10:00', '19:00'),
(2, 5, '10:00', '19:00'),
(2, 6, '10:00', '19:00'),
(3, 2, '09:00', '17:00'),
(3, 4, '09:00', '17:00');

-- Категории автомобилей
INSERT INTO car_categories (category_id, name) VALUES
(1, 'Легковые'),
(2, 'Кроссоверы'),
(3, 'Внедорожники');

-- Клиенты и автомобили
INSERT INTO clients (client_id, full_name, phone) VALUES
(1, 'Кузнецов Алексей Сергеевич',  '+7 (917) 555-10-10'),
(2, 'Смирнова Ольга Викторовна',   '+7 (937) 555-20-20'),
(3, 'Морозов Дмитрий Павлович',    '+7 (947) 555-30-30');

INSERT INTO cars (car_id, client_id, category_id, model, license_plate) VALUES
(1, 1, 1, 'Lada Vesta',     'А123ВС77'),
(2, 2, 2, 'Kia Sportage',   'В456ЕК12'),
(3, 3, 1, 'Hyundai Solaris','Е789КМ34'),
(4, 1, 3, 'UAZ Patriot',    'О321РТ56');

-- Услуги: продолжительность в минутах, цена по категории автомобиля
INSERT INTO services (service_id, category_id, name, duration_minutes, price) VALUES
(1, 1, 'Замена масла',            60,  1500.0),
(2, 1, 'Замена тормозных колодок',120, 3000.0),
(3, 1, 'Диагностика двигателя',   90,  2500.0),
(4, 2, 'Замена масла',            60,  2000.0),
(5, 2, 'Замена тормозных колодок',150, 4000.0),
(6, 3, 'Развал-схождение',        180, 6000.0),
(7, 2, 'Диагностика двигателя',   90,  3000.0);

-- Специализация мастеров
INSERT INTO master_services (employee_id, service_id) VALUES
(1, 1), (1, 2), (1, 3), (1, 4),   -- Иванов: все работы по легковым + масло кроссоверов
(2, 2), (2, 5), (2, 7),           -- Петров: колодки и диагностика
(3, 1), (3, 3), (3, 6);           -- Сидоров

-- Предварительная запись (с учётом графика, специализации, категории
-- и занятости мастера; интервалы не пересекаются)
INSERT INTO appointments (appointment_id, car_id, employee_id, service_id, appointment_datetime, status, created_at) VALUES
(1, 1, 1, 1, '2025-11-10 09:00', 'выполнен', '2025-11-03 12:00:00'),
(2, 2, 1, 4, '2025-11-10 10:00', 'выполнен', '2025-11-03 12:05:00'),
(3, 3, 1, 2, '2025-11-11 10:00', 'выполнен', '2025-11-04 09:00:00'),
(4, 1, 1, 3, '2025-11-12 13:00', 'записан',  '2025-11-05 15:30:00'),
(5, 4, 3, 6, '2025-11-13 09:00', 'выполнен', '2025-11-06 10:00:00'),
(6, 2, 2, 5, '2025-11-15 10:00', 'выполнен', '2025-11-08 11:00:00');

-- Фактически выполненные работы (цена на момент работы)
INSERT INTO completed_works (work_id, appointment_id, work_date, price) VALUES
(1, 1, '2025-11-10', 1500.0),
(2, 2, '2025-11-10', 2000.0),
(3, 3, '2025-11-11', 3000.0),
(4, 5, '2025-11-13', 6000.0),
(5, 6, '2025-11-15', 4000.0);

COMMIT;
