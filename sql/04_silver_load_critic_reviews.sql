CREATE OR ALTER PROCEDURE traininguserschema07.sp_load_critic_reviews_silver
AS
BEGIN
    SET NOCOUNT ON;

    /* -----------------------------
       1) DIM REVIEW DATE
    ------------------------------ */
    ;WITH src_dates AS (
        SELECT DISTINCT
            TRY_CONVERT(DATE, b.review_date) AS full_date
        FROM traininguserschema07.bronze_critic_reviews_raw b
        WHERE TRY_CONVERT(DATE, b.review_date) IS NOT NULL
          AND NOT EXISTS (
                SELECT 1
                FROM traininguserschema07.silver_critic_reviews_rejects r
                WHERE ISNULL(LTRIM(RTRIM(r.rotten_tomatoes_link)), '') = ISNULL(LTRIM(RTRIM(b.rotten_tomatoes_link)), '')
                  AND ISNULL(LTRIM(RTRIM(r.critic_name)), '') = ISNULL(LTRIM(RTRIM(b.critic_name)), '')
                  AND ISNULL(LTRIM(RTRIM(r.publisher_name)), '') = ISNULL(LTRIM(RTRIM(b.publisher_name)), '')
                  AND ISNULL(LTRIM(RTRIM(r.review_date)), '') = ISNULL(LTRIM(RTRIM(b.review_date)), '')
          )
    )
    MERGE traininguserschema07.silver_dim_review_date AS tgt
    USING (
        SELECT
            CONVERT(INT, FORMAT(full_date, 'yyyyMMdd')) AS date_key,
            full_date,
            YEAR(full_date) AS review_year,
            MONTH(full_date) AS review_month,
            DATENAME(MONTH, full_date) AS review_month_name,
            DATEPART(QUARTER, full_date) AS review_quarter,
            DAY(full_date) AS review_day,
            DATEPART(WEEKDAY, full_date) AS review_weekday,
            DATENAME(WEEKDAY, full_date) AS review_weekday_name
        FROM src_dates
    ) AS src
    ON tgt.date_key = src.date_key
    WHEN NOT MATCHED THEN
        INSERT (
            date_key,
            full_date,
            review_year,
            review_month,
            review_month_name,
            review_quarter,
            review_day,
            review_weekday,
            review_weekday_name
        )
        VALUES (
            src.date_key,
            src.full_date,
            src.review_year,
            src.review_month,
            src.review_month_name,
            src.review_quarter,
            src.review_day,
            src.review_weekday,
            src.review_weekday_name
        );

    /* -----------------------------
       2) DIM PUBLISHER
    ------------------------------ */
    MERGE traininguserschema07.silver_dim_publisher AS tgt
    USING (
        SELECT DISTINCT
            NULLIF(LTRIM(RTRIM(b.publisher_name)), '') AS publisher_name_clean
        FROM traininguserschema07.bronze_critic_reviews_raw b
        WHERE b.publisher_name IS NOT NULL
          AND LTRIM(RTRIM(b.publisher_name)) <> ''
          AND NOT EXISTS (
                SELECT 1
                FROM traininguserschema07.silver_critic_reviews_rejects r
                WHERE ISNULL(LTRIM(RTRIM(r.rotten_tomatoes_link)), '') = ISNULL(LTRIM(RTRIM(b.rotten_tomatoes_link)), '')
                  AND ISNULL(LTRIM(RTRIM(r.critic_name)), '') = ISNULL(LTRIM(RTRIM(b.critic_name)), '')
                  AND ISNULL(LTRIM(RTRIM(r.publisher_name)), '') = ISNULL(LTRIM(RTRIM(b.publisher_name)), '')
                  AND ISNULL(LTRIM(RTRIM(r.review_date)), '') = ISNULL(LTRIM(RTRIM(b.review_date)), '')
          )
    ) AS src
    ON tgt.publisher_name = src.publisher_name_clean
    WHEN NOT MATCHED THEN
        INSERT (publisher_name)
        VALUES (src.publisher_name_clean);

    /* -----------------------------
       3) DIM CRITIC
    ------------------------------ */
    MERGE traininguserschema07.silver_dim_critic AS tgt
    USING (
        SELECT
            LTRIM(RTRIM(b.critic_name)) AS critic_name_clean,
            MAX(
                CASE
                    WHEN UPPER(LTRIM(RTRIM(b.top_critic))) IN ('TRUE','YES','Y','1') THEN 'Yes'
                    WHEN UPPER(LTRIM(RTRIM(b.top_critic))) IN ('FALSE','NO','N','0') THEN 'No'
                    ELSE 'No'
                END
            ) AS top_critic_clean
        FROM traininguserschema07.bronze_critic_reviews_raw b
        WHERE b.critic_name IS NOT NULL
          AND LTRIM(RTRIM(b.critic_name)) <> ''
          AND NOT EXISTS (
                SELECT 1
                FROM traininguserschema07.silver_critic_reviews_rejects r
                WHERE ISNULL(LTRIM(RTRIM(r.rotten_tomatoes_link)), '') = ISNULL(LTRIM(RTRIM(b.rotten_tomatoes_link)), '')
                  AND ISNULL(LTRIM(RTRIM(r.critic_name)), '') = ISNULL(LTRIM(RTRIM(b.critic_name)), '')
                  AND ISNULL(LTRIM(RTRIM(r.publisher_name)), '') = ISNULL(LTRIM(RTRIM(b.publisher_name)), '')
                  AND ISNULL(LTRIM(RTRIM(r.review_date)), '') = ISNULL(LTRIM(RTRIM(b.review_date)), '')
          )
        GROUP BY LTRIM(RTRIM(b.critic_name))
    ) AS src
    ON tgt.critic_name = src.critic_name_clean
    WHEN MATCHED THEN
        UPDATE SET tgt.top_critic = src.top_critic_clean
    WHEN NOT MATCHED THEN
        INSERT (critic_name, top_critic)
        VALUES (src.critic_name_clean, src.top_critic_clean);

    /* -----------------------------
       4) FACT CRITIC REVIEWS
    ------------------------------ */
    ;WITH src AS (
        SELECT
            LTRIM(RTRIM(b.rotten_tomatoes_link)) AS rotten_tomatoes_link,
            NULLIF(LTRIM(RTRIM(b.critic_name)), '') AS critic_name_clean,
            NULLIF(LTRIM(RTRIM(b.publisher_name)), '') AS publisher_name_clean,
            TRY_CONVERT(DATE, b.review_date) AS review_dt,

            CASE
                WHEN b.review_type IS NULL OR LTRIM(RTRIM(b.review_type)) = '' THEN NULL
                WHEN UPPER(LTRIM(RTRIM(b.review_type))) = 'FRESH' THEN 'Fresh'
                WHEN UPPER(LTRIM(RTRIM(b.review_type))) = 'ROTTEN' THEN 'Rotten'
                ELSE LTRIM(RTRIM(b.review_type))
            END AS review_type_clean,

            NULLIF(
                REPLACE(REPLACE(REPLACE(UPPER(LTRIM(RTRIM(b.review_score))), '  ', ' '), ' -', '-'), '- ', '-'),
                ''
            ) AS score_clean,

            NULLIF(LTRIM(RTRIM(b.review_content)), '') AS review_content_clean
        FROM traininguserschema07.bronze_critic_reviews_raw b
        WHERE b.rotten_tomatoes_link IS NOT NULL
          AND LTRIM(RTRIM(b.rotten_tomatoes_link)) <> ''
          AND b.critic_name IS NOT NULL
          AND LTRIM(RTRIM(b.critic_name)) <> ''
          AND TRY_CONVERT(DATE, b.review_date) IS NOT NULL
          AND NOT EXISTS (
                SELECT 1
                FROM traininguserschema07.silver_critic_reviews_rejects r
                WHERE ISNULL(LTRIM(RTRIM(r.rotten_tomatoes_link)), '') = ISNULL(LTRIM(RTRIM(b.rotten_tomatoes_link)), '')
                  AND ISNULL(LTRIM(RTRIM(r.critic_name)), '') = ISNULL(LTRIM(RTRIM(b.critic_name)), '')
                  AND ISNULL(LTRIM(RTRIM(r.publisher_name)), '') = ISNULL(LTRIM(RTRIM(b.publisher_name)), '')
                  AND ISNULL(LTRIM(RTRIM(r.review_date)), '') = ISNULL(LTRIM(RTRIM(b.review_date)), '')
          )
    ),
    parsed AS (
        SELECT
            *,
            TRY_CONVERT(DECIMAL(18,6), score_clean) AS score_value,
            TRY_CONVERT(DECIMAL(18,6), LEFT(score_clean, CHARINDEX('/', score_clean) - 1)) AS score_num,
            TRY_CONVERT(DECIMAL(18,6), SUBSTRING(score_clean, CHARINDEX('/', score_clean) + 1, 100)) AS score_den
        FROM src
    ),
    final_rows AS (
        SELECT
            rotten_tomatoes_link,
            critic_name_clean,
            publisher_name_clean,
            CONVERT(INT, FORMAT(review_dt, 'yyyyMMdd')) AS date_key,
            review_type_clean,
            CASE
                WHEN score_clean IS NULL THEN NULL
                WHEN score_clean = 'A+' THEN CAST(100.00 AS DECIMAL(10,2))
                WHEN score_clean = 'A'  THEN CAST(95.00 AS DECIMAL(10,2))
                WHEN score_clean = 'A-' THEN CAST(90.00 AS DECIMAL(10,2))
                WHEN score_clean = 'B+' THEN CAST(85.00 AS DECIMAL(10,2))
                WHEN score_clean = 'B'  THEN CAST(80.00 AS DECIMAL(10,2))
                WHEN score_clean = 'B-' THEN CAST(75.00 AS DECIMAL(10,2))
                WHEN score_clean = 'C+' THEN CAST(70.00 AS DECIMAL(10,2))
                WHEN score_clean = 'C'  THEN CAST(65.00 AS DECIMAL(10,2))
                WHEN score_clean = 'C-' THEN CAST(60.00 AS DECIMAL(10,2))
                WHEN score_clean = 'D+' THEN CAST(55.00 AS DECIMAL(10,2))
                WHEN score_clean = 'D'  THEN CAST(50.00 AS DECIMAL(10,2))
                WHEN score_clean = 'D-' THEN CAST(45.00 AS DECIMAL(10,2))
                WHEN score_clean = 'F'  THEN CAST(0.00 AS DECIMAL(10,2))
                WHEN score_value BETWEEN 0 AND 100
                    THEN CAST(score_value AS DECIMAL(10,2))
                WHEN score_clean LIKE '%/%'
                     AND CHARINDEX('/', score_clean) > 1
                     AND score_num IS NOT NULL
                     AND score_den IS NOT NULL
                     AND score_den > 0
                     AND (score_num / score_den) * 100 BETWEEN 0 AND 100
                    THEN CAST((score_num / score_den) * 100 AS DECIMAL(10,2))
                ELSE NULL
            END AS review_score,
            review_content_clean
        FROM parsed
        WHERE score_clean IS NULL
           OR score_clean IN ('A+','A','A-','B+','B','B-','C+','C','C-','D+','D','D-','F')
           OR score_value BETWEEN 0 AND 100
           OR (
                score_clean LIKE '%/%'
                AND CHARINDEX('/', score_clean) > 1
                AND score_num IS NOT NULL
                AND score_den IS NOT NULL
                AND score_den > 0
                AND (score_num / score_den) * 100 BETWEEN 0 AND 100
           )
    )
    INSERT INTO traininguserschema07.silver_fact_critic_reviews (
        rotten_tomatoes_link,
        publisher_key,
        critic_key,
        date_key,
        review_type,
        review_score,
        review_content
    )
    SELECT
        f.rotten_tomatoes_link,
        p.publisher_key,
        c.critic_key,
        f.date_key,
        f.review_type_clean,
        f.review_score,
        f.review_content_clean
    FROM final_rows f
    LEFT JOIN traininguserschema07.silver_dim_publisher p
        ON p.publisher_name = f.publisher_name_clean
    LEFT JOIN traininguserschema07.silver_dim_critic c
        ON c.critic_name = f.critic_name_clean
    WHERE p.publisher_key IS NOT NULL
      AND c.critic_key IS NOT NULL
      AND NOT EXISTS (
            SELECT 1
            FROM traininguserschema07.silver_fact_critic_reviews x
            WHERE x.rotten_tomatoes_link = f.rotten_tomatoes_link
              AND x.date_key = f.date_key
              AND x.publisher_key = p.publisher_key
              AND x.critic_key = c.critic_key
              AND ISNULL(x.review_content, '') = ISNULL(f.review_content_clean, '')
      );
END;