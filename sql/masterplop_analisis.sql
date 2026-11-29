-- Unifico los tipos de tarjeta y los nombres de países. El CSV trae fechas con barras y con guiones.
CREATE OR REPLACE TABLE transacciones_limpias AS
SELECT
    card_id,
    product_name,
    CASE
        WHEN lower(strip_accents(trim(product_type))) IN ('credito', 'credit')
            THEN 'Crédito'
        WHEN lower(strip_accents(trim(product_type))) IN ('debito', 'debit')
            THEN 'Débito'
        ELSE trim(product_type)
    END AS product_type,
    amt,
    is_xb,
    is_contactless,
    CAST(
        COALESCE(
            try_strptime(prch_date, '%d/%m/%Y'),
            try_strptime(prch_date, '%d-%m-%Y')
        ) AS DATE
    ) AS fecha_compra,
    CASE
        WHEN lower(strip_accents(trim(ctry_card))) IN ('brasil', 'brazil') THEN 'Brasil'
        WHEN lower(strip_accents(trim(ctry_card))) = 'mexico' THEN 'México'
        WHEN lower(strip_accents(trim(ctry_card))) = 'peru' THEN 'Perú'
        WHEN lower(strip_accents(trim(ctry_card))) = 'panama' THEN 'Panamá'
        WHEN lower(strip_accents(trim(ctry_card))) = 'republica dominicana'
            THEN 'República Dominicana'
        ELSE trim(ctry_card)
    END AS pais_tarjeta,

    CASE
        WHEN lower(strip_accents(trim(ctry_mrch))) IN ('brasil', 'brazil') THEN 'Brasil'
        WHEN lower(strip_accents(trim(ctry_mrch))) = 'mexico' THEN 'México'
        WHEN lower(strip_accents(trim(ctry_mrch))) = 'peru' THEN 'Perú'
        WHEN lower(strip_accents(trim(ctry_mrch))) = 'panama' THEN 'Panamá'
        WHEN lower(strip_accents(trim(ctry_mrch))) = 'republica dominicana'
            THEN 'República Dominicana'
        ELSE trim(ctry_mrch)
    END AS pais_comercio,
    mrch AS comercio,
    mcg_id
FROM read_csv_auto(
    'db_transac.csv',
    header = true
);

SELECT
    COUNT(*) AS transacciones,
    MIN(fecha_compra) AS primera_fecha,
    MAX(fecha_compra) AS ultima_fecha,
    COUNT(DISTINCT card_id) AS tarjetas_unicas
FROM transacciones_limpias;

-- Sumo las compras elegibles de mayo por tarjeta antes de aplicar el 7 % y el tope de USD 50.
CREATE OR REPLACE TABLE cashback_mayo_2024 AS
SELECT
    card_id,
    ROUND(SUM(amt), 2) AS gasto_elegible_usd,
    CAST(
        LEAST(SUM(amt) * 0.07, 50.00)
        AS DECIMAL(18, 2)
    ) AS cashback_usd
FROM transacciones_limpias
WHERE product_type = 'Crédito'
  AND pais_tarjeta = 'Chile'
  AND trim(pais_comercio) <> 'Chile'
  AND fecha_compra >= DATE '2024-05-01'
  AND fecha_compra < DATE '2024-06-01'
GROUP BY card_id;

SELECT
    COUNT(*) AS tarjetas_impactadas,
    ROUND(SUM(cashback_usd), 2) AS costo_total_cashback_usd,
    ROUND(SUM(gasto_elegible_usd), 2) AS gasto_elegible_total_usd,
    SUM(CASE WHEN cashback_usd = 50 THEN 1 ELSE 0 END) AS tarjetas_con_tope
FROM cashback_mayo_2024;

-- Cargo la extensión para leer el maestro de categorías desde Excel.
INSTALL excel;

LOAD excel;

CREATE OR REPLACE TABLE categorias_mcg AS
SELECT *
FROM read_xlsx(
    'mcg_list.xlsx',
    header = true
);

SELECT *
FROM categorias_mcg
LIMIT 10;

-- Cada tarjeta se cuenta una vez por trimestre y tipo.
CREATE OR REPLACE TABLE kpi_volumen_trimestral AS
SELECT
    date_trunc('quarter', fecha_compra)::DATE AS trimestre_inicio,
    'Q' || quarter(fecha_compra) || ' ' || year(fecha_compra) AS trimestre,
    product_type,
    COUNT(DISTINCT card_id) AS tarjetas_con_transacciones
FROM transacciones_limpias
GROUP BY 1, 2, 3
ORDER BY trimestre_inicio, product_type;

-- Divido el gasto de crédito por la cantidad de tarjetas de crédito activas.
CREATE OR REPLACE TABLE kpi_ticket_trimestral AS
SELECT
    date_trunc('quarter', fecha_compra)::DATE AS trimestre_inicio,
    'Q' || quarter(fecha_compra) || ' ' || year(fecha_compra) AS trimestre,
    ROUND(SUM(amt) / COUNT(DISTINCT card_id), 2) AS ticket_promedio_usd,
    COUNT(DISTINCT card_id) AS tarjetas_credito
FROM transacciones_limpias
WHERE product_type = 'Crédito'
GROUP BY 1, 2
ORDER BY trimestre_inicio;

SELECT * FROM kpi_volumen_trimestral;

SELECT * FROM kpi_ticket_trimestral;

-- Aquí el promedio es por transacción, agrupado por producto y país de emisión.
CREATE OR REPLACE TABLE kpi_ticket_regional AS
WITH transacciones_sudamerica AS (
    SELECT
        CASE
            WHEN lower(strip_accents(trim(pais_tarjeta))) IN ('argentina') THEN 'Argentina'
            WHEN lower(strip_accents(trim(pais_tarjeta))) IN ('bolivia') THEN 'Bolivia'
            WHEN lower(strip_accents(trim(pais_tarjeta))) IN ('brasil', 'brazil') THEN 'Brasil'
            WHEN lower(strip_accents(trim(pais_tarjeta))) IN ('chile') THEN 'Chile'
            WHEN lower(strip_accents(trim(pais_tarjeta))) IN ('colombia') THEN 'Colombia'
            WHEN lower(strip_accents(trim(pais_tarjeta))) IN ('ecuador') THEN 'Ecuador'
            WHEN lower(strip_accents(trim(pais_tarjeta))) IN ('paraguay') THEN 'Paraguay'
            WHEN lower(strip_accents(trim(pais_tarjeta))) IN ('peru') THEN 'Perú'
            WHEN lower(strip_accents(trim(pais_tarjeta))) IN ('uruguay') THEN 'Uruguay'
        END AS pais,
        product_name,
        amt
    FROM transacciones_limpias
    WHERE product_type = 'Crédito'
)
SELECT
    pais,
    product_name,
    ROUND(AVG(amt), 2) AS ticket_promedio_usd,
    COUNT(*) AS transacciones
FROM transacciones_sudamerica
WHERE pais IS NOT NULL
GROUP BY 1, 2
ORDER BY pais, product_name;

-- Calculo la participación sobre todas las categorías del maestro antes de limitar el ranking a diez.
CREATE OR REPLACE TABLE kpi_top_mcg AS
WITH gasto_por_categoria AS (
    SELECT
        c.mcg_name,
        SUM(t.amt) AS gasto_usd,
        COUNT(*) AS transacciones
    FROM transacciones_limpias t
    INNER JOIN categorias_mcg c
        ON t.mcg_id = c.mcg
    GROUP BY c.mcg_name
),
gasto_total AS (
    SELECT SUM(gasto_usd) AS total_usd
    FROM gasto_por_categoria
)
SELECT
    DENSE_RANK() OVER (ORDER BY gasto_usd DESC) AS ranking,
    mcg_name,
    ROUND(gasto_usd, 2) AS gasto_usd,
    ROUND(100.0 * gasto_usd / total_usd, 2) AS porcentaje_gasto,
    transacciones
FROM gasto_por_categoria
CROSS JOIN gasto_total
ORDER BY gasto_usd DESC
LIMIT 10;

CREATE OR REPLACE TABLE kpi_adopcion_contactless AS
SELECT
    pais_tarjeta,
    ROUND(
        100.0 * SUM(CASE WHEN is_contactless = 1 THEN amt ELSE 0 END)
        / NULLIF(SUM(amt), 0),
        2
    ) AS porcentaje_gasto_contactless,
    ROUND(SUM(CASE WHEN is_contactless = 1 THEN amt ELSE 0 END), 2)
        AS gasto_contactless_usd,
    ROUND(SUM(amt), 2) AS gasto_total_usd
FROM transacciones_limpias
GROUP BY pais_tarjeta
ORDER BY porcentaje_gasto_contactless DESC;

SELECT * FROM kpi_ticket_regional;
SELECT * FROM kpi_top_mcg;
SELECT * FROM kpi_adopcion_contactless;

CREATE OR REPLACE TABLE kpi_cashback_mayo AS
SELECT
    COUNT(*) AS tarjetas_impactadas,
    ROUND(SUM(cashback_usd), 2) AS costo_total_cashback_usd,
    ROUND(SUM(gasto_elegible_usd), 2) AS gasto_elegible_total_usd,
    SUM(CASE WHEN cashback_usd = 50 THEN 1 ELSE 0 END) AS tarjetas_con_tope
FROM cashback_mayo_2024;

-- Exporto las tablas agregadas que usa el informe de Power BI.
COPY kpi_volumen_trimestral
TO 'kpi_volumen_trimestral.csv'
(HEADER, DELIMITER ',');

COPY kpi_ticket_trimestral
TO 'kpi_ticket_trimestral.csv'
(HEADER, DELIMITER ',');

COPY kpi_ticket_regional
TO 'kpi_ticket_regional.csv'
(HEADER, DELIMITER ',');

COPY kpi_top_mcg
TO 'kpi_top_mcg.csv'
(HEADER, DELIMITER ',');

COPY kpi_adopcion_contactless
TO 'kpi_adopcion_contactless.csv'
(HEADER, DELIMITER ',');

COPY kpi_cashback_mayo
TO 'kpi_cashback_mayo.csv'
(HEADER, DELIMITER ',');
