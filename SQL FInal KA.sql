CREATE DATABASE Customer_transactions;

UPDATE customers SET Gender = NULL WHERE Gender ='';
UPDATE customers SET Age = NULL WHERE Age ='';
ALTER TABLE customers MODIFY Age INT NULL;

SELECT * FROM customers;

CREATE TABLE transactions 
(data_new DATE,
Id_check INT,
ID_client INT,
Count_products DECIMAL(10,3),
Sum_payment DECIMAL(10,2));

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\transactions_final.csv"
INTO TABLE transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;
SELECT * FROM transactions;


SELECT 
    ID_client,
    AVG(Sum_payment) AS avg_check, -- Средний чек за период
    SUM(Sum_payment) / 12 AS avg_month, -- средняя сумма покупок за месяц
    COUNT(Id_check) AS total_operations -- количество всех операций по клиенту за период
FROM transactions
WHERE data_new >= '2015-06-01'
  AND data_new <= '2016-06-01'
GROUP BY ID_client
HAVING COUNT(DISTINCT DATE_FORMAT(data_new, '%Y-%m')) = 12;


SELECT
    DATE_FORMAT(t.data_new, '%Y-%m') AS month,
    AVG(t.Sum_payment)AS avg_check, -- средняя сумма чека в месяц
    COUNT(t.Id_check)AS total_ops, -- cреднее количество операций в месяц
    COUNT(DISTINCT t.ID_client) AS count_clients, -- среднее количество клиентов, которые совершали операции

    COUNT(t.Id_check) * 100.0 / (SELECT COUNT(*) FROM transactions) AS pct_ops,  -- доля операций от годового итога
    SUM(t.Sum_payment) * 100.0 / (SELECT SUM(Sum_payment) FROM transactions) AS pct_sum, -- доля суммы от годового итога

    
    SUM(CASE WHEN c.Gender = 'M' THEN 1 ELSE 0 END) * 100.0 / COUNT(t.Id_check) AS pct_male, -- доля операций M
    SUM(CASE WHEN c.Gender = 'F' THEN 1 ELSE 0 END) * 100.0 / COUNT(t.Id_check)AS pct_female, -- доля операций F
    SUM(CASE WHEN c.Gender NOT IN ('M','F') OR c.Gender IS NULL THEN 1 ELSE 0 END) * 100.0 / COUNT(t.Id_check) AS pct_na, -- доля операций NA

 
    SUM(CASE WHEN c.Gender = 'M' THEN t.Sum_payment ELSE 0 END) * 100.0 / SUM(t.Sum_payment) AS pct_spend_male,    -- доля затрат M
    SUM(CASE WHEN c.Gender = 'F' THEN t.Sum_payment ELSE 0 END) * 100.0 / SUM(t.Sum_payment) AS pct_spend_female, -- доля затрат F
    SUM(CASE WHEN c.Gender NOT IN ('M','F') OR c.Gender IS NULL THEN t.Sum_payment ELSE 0 END) * 100.0 / SUM(t.Sum_payment) AS pct_spend_na -- доля затрат NA

FROM transactions t
JOIN customers c ON t.ID_client = c.Id_client
WHERE t.data_new >= '2015-06-01'
  AND t.data_new <= '2016-06-01'
GROUP BY DATE_FORMAT(t.data_new, '%Y-%m')
ORDER BY month;

-- с параметрами сумма и количество операций за весь период, и поквартально - средние показатели и %.
 SELECT
    CASE
		WHEN c.Age < 10 THEN 'до 10'
        WHEN c.Age BETWEEN 10 AND 19 THEN '10-19'
        WHEN c.Age BETWEEN 20 AND 29 THEN '20-29'
        WHEN c.Age BETWEEN 30 AND 39 THEN '30-39'
        WHEN c.Age BETWEEN 40 AND 49 THEN '40-49'
        WHEN c.Age BETWEEN 50 AND 59 THEN '50-59'
        WHEN c.Age BETWEEN 60 AND 69 THEN '60-69'
        WHEN c.Age IS NULL THEN 'неизвестно'
        ELSE '70+'
    END AS age_group, -- возрастные группы клиентов с шагом 10 лет и у которых нет данной информации
    
    SUM(t.Sum_payment) AS total_payment, -- сумма за весь период
    COUNT(t.Id_check) AS total_ops -- количество операций за весь период

FROM transactions t
JOIN customers c ON t.ID_client = c.Id_client
WHERE t.data_new >= '2015-06-01'
  AND t.data_new <= '2016-06-01'
GROUP BY age_group
ORDER BY MIN(c.Age);
	




WITH age_data AS (
    -- Считаем возрастную группу и квартал для каждой транзакции
    SELECT
        t.Id_check,
        t.ID_client,
        t.Sum_payment,
        t.data_new,
        CONCAT(YEAR(t.data_new), ' Q', QUARTER(t.data_new)) AS quarter,
	CASE
		WHEN c.Age < 10 THEN 'до 10'
        WHEN c.Age BETWEEN 10 AND 19 THEN '10-19'
        WHEN c.Age BETWEEN 20 AND 29 THEN '20-29'
        WHEN c.Age BETWEEN 30 AND 39 THEN '30-39'
        WHEN c.Age BETWEEN 40 AND 49 THEN '40-49'
        WHEN c.Age BETWEEN 50 AND 59 THEN '50-59'
        WHEN c.Age BETWEEN 60 AND 69 THEN '60-69'
        WHEN c.Age IS NULL THEN 'нет данных'
        ELSE '70+'
        END AS age_group
    FROM transactions t
    JOIN customers c ON t.ID_client = c.Id_client),

yearly AS (
    -- Годовые итоги по каждой возрастной группе
    SELECT
        age_group,
        SUM(Sum_payment)  AS total_sum_year,
        COUNT(Id_check)   AS total_ops_year
    FROM age_data
    GROUP BY age_group
)

-- Финальный запрос
SELECT
    a.age_group,
    a.quarter,

    -- Годовые итоги по группе (одинаковые для всех кварталов группы)
    y.total_sum_year,
    y.total_ops_year,

    -- Показатели за квартал
    SUM(a.Sum_payment)              AS quarter_sum,
    COUNT(a.Id_check)               AS quarter_ops,
    AVG(a.Sum_payment)              AS avg_check,
    COUNT(DISTINCT a.ID_client)     AS unique_clients,

    -- % квартала от годового итога группы
    SUM(a.Sum_payment)  * 100.0 / y.total_sum_year  AS pct_sum,
    COUNT(a.Id_check)   * 100.0 / y.total_ops_year  AS pct_ops

FROM age_data a
JOIN yearly y ON a.age_group = y.age_group
GROUP BY a.age_group, a.quarter, y.total_sum_year, y.total_ops_year
ORDER BY a.age_group, a.quarter;
