-- 1. СОЗДАНИЕ ТАБЛИЦ
CREATE TABLE students (
    student_id SERIAL PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    group_number VARCHAR(10) NOT NULL
);

CREATE TABLE subjects (
    subject_id SERIAL PRIMARY KEY,
    subject_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE grades (
    grade_id SERIAL PRIMARY KEY,
    student_id INTEGER REFERENCES students(student_id),
    subject_id INTEGER REFERENCES subjects(subject_id),
    grade INTEGER CHECK (grade BETWEEN 1 AND 5)
);

CREATE TABLE attendance (
    attendance_id SERIAL PRIMARY KEY,
    student_id INTEGER REFERENCES students(student_id),
    date_attended DATE NOT NULL,
    status VARCHAR(20) CHECK (status IN ('присутствовал', 'отсутствовал'))
);

CREATE TABLE notes (
    note_id SERIAL PRIMARY KEY,
    student_id INTEGER REFERENCES students(student_id),
    note_text TEXT NOT NULL
);

-- 2. ДАННЫЕ
INSERT INTO students (full_name, group_number) VALUES
('Сухов Иван Алекссеевич', 'ИУ1-11Б'),
('Крупенко Елена Олеговна', 'ИУ1-11Б'),
('Страданченков Александр Николаевич', 'ИУ1-11Б'),
('Леончик Тимофей Сергеевич ', 'ИУ1-11Б'),
('Момотов Артем Сергеевич', 'ИУ1-11Б'),
('Федорова Мария Антоновна', 'ИУ1-11Б');

INSERT INTO subjects (subject_name) VALUES
('Математический анализ'),
('Аналитическая геометрия'),
('Информатика');

INSERT INTO grades (student_id, subject_id, grade)
SELECT s.student_id, sub.subject_id, 
       CASE WHEN sub.subject_name = 'Информатика' THEN 4 ELSE 3 + (s.student_id % 3) END
FROM students s, subjects sub;

INSERT INTO attendance (student_id, date_attended, status)
SELECT student_id, '2024-01-15', 'присутствовал' FROM students
UNION ALL
SELECT student_id, '2024-01-16', CASE WHEN student_id % 5 = 0 THEN 'отсутствовал' ELSE 'присутствовал' END 
FROM students;

INSERT INTO notes (student_id, note_text) VALUES
(1, 'Любит информатику'),
(2, 'Нужна помощь по информатике'),
(3, 'Редко посещает занятия'),
(4, 'Отличник по всем предметам'),
(5, 'Хорошо работает в команде'),
(6, 'Прогресс по информатике');

-- 3. ИНДЕКСЫ
CREATE INDEX idx_students_group ON students(group_number);
CREATE INDEX idx_grades_student ON grades(student_id);
CREATE INDEX idx_notes_search ON notes USING gin(to_tsvector('russian', note_text));

-- 4. ПРЕДСТАВЛЕНИЕ
CREATE VIEW student_avg_grades AS
SELECT s.student_id, s.full_name, ROUND(AVG(g.grade), 2) as avg_grade
FROM students s
LEFT JOIN grades g ON s.student_id = g.student_id
GROUP BY s.student_id, s.full_name;

-- 5. ТРАНЗАКЦИЯ (добавление студента с оценками)
BEGIN;
INSERT INTO students (full_name, group_number) VALUES ('Леончик Тимофей Сергеевич', 'ИУ1-11Б');
INSERT INTO grades (student_id, subject_id, grade) 
VALUES (currval('students_student_id_seq'), 1, 4),
       (currval('students_student_id_seq'), 2, 5),
       (currval('students_student_id_seq'), 3, 4);
COMMIT;

-- 6. ЗАПРОСЫ

-- 1) 5 одногруппников (2 до и 3 после по student_id)
SELECT * FROM students 
WHERE group_number = 'ИВТ-101' 
  AND student_id BETWEEN 2 AND 6 
ORDER BY student_id;

-- 2) Средний балл студента
SELECT * FROM student_avg_grades WHERE full_name = 'Сухов Иван Алексеевич';

-- 3) Средний балл по Информатике
SELECT ROUND(AVG(grade), 2) FROM grades g
JOIN subjects s ON g.subject_id = s.subject_id
WHERE s.subject_name = 'Информатика';

-- 4) Поиск по заметкам
SELECT s.full_name, n.note_text 
FROM notes n
JOIN students s ON n.student_id = s.student_id
WHERE to_tsvector('russian', n.note_text) @@ to_tsquery('russian', 'Информатика');

-- 5) Обновление посещаемости
BEGIN;
UPDATE attendance 
SET status = 'отсутствовал' 
WHERE student_id = 1 AND date_attended = '2024-01-15';
COMMIT;
