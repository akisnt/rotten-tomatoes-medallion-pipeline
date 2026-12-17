;WITH src AS (
    SELECT
        rotten_tomatoes_link,
        critic_name,
        top_critic,
        publisher_name,
        review_type,
        review_score,
        review_date,
        review_content,
        LTRIM(RTRIM(rotten_tomatoes_link)) AS link_clean,
        LTRIM(RTRIM(critic_name)) AS critic_clean,
        TRY_CONVERT(DATE, review_date) AS review_dt,
        NULLIF(
            REPLACE(REPLACE(REPLACE(UPPER(LTRIM(RTRIM(review_score))), '  ', ' '), ' -', '-'), '- ', '-'),
            ''
        ) AS score_clean
    FROM traininguserschema07.bronze_critic_reviews_raw
),
parsed AS (
    SELECT
        *,
        TRY_CONVERT(DECIMAL(18,6), score_clean) AS score_value,
        TRY_CONVERT(DECIMAL(18,6), LEFT(score_clean, CHARINDEX('/', score_clean) - 1)) AS score_num,
        TRY_CONVERT(DECIMAL(18,6), SUBSTRING(score_clean, CHARINDEX('/', score_clean) + 1, 100)) AS score_den
    FROM src
)
INSERT INTO traininguserschema07.silver_critic_reviews_rejects (
    rotten_tomatoes_link,
    critic_name,
    top_critic,
    publisher_name,
    review_type,
    review_score,
    review_date,
    review_content,
    reject_reason,
    source_file,
    ingestion_utc
)
SELECT
    rotten_tomatoes_link,
    critic_name,
    top_critic,
    publisher_name,
    review_type,
    review_score,
    review_date,
    review_content,
    CASE
        WHEN rotten_tomatoes_link IS NULL OR link_clean = ''
            THEN 'Missing rotten_tomatoes_link'
        WHEN critic_name IS NULL OR critic_clean = ''
            THEN 'Missing critic_name'
        WHEN review_date IS NULL OR LTRIM(RTRIM(review_date)) = ''
            THEN 'Missing review_date'
        WHEN review_dt IS NULL
            THEN 'Invalid review_date'
        WHEN YEAR(review_dt) < 1998 OR YEAR(review_dt) > YEAR(GETDATE())
            THEN 'review_date out of allowed range'
        WHEN score_clean IS NOT NULL
             AND NOT (
                    score_clean IN ('A+','A','A-','B+','B','B-','C+','C','C-','D+','D','D-','F')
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
            THEN 'Invalid review_score format'
        ELSE 'Unknown validation failure'
    END AS reject_reason,
    NULL AS source_file,
    SYSUTCDATETIME() AS ingestion_utc
FROM parsed
WHERE
       rotten_tomatoes_link IS NULL
    OR link_clean = ''
    OR critic_name IS NULL
    OR critic_clean = ''
    OR review_date IS NULL
    OR LTRIM(RTRIM(review_date)) = ''
    OR review_dt IS NULL
    OR YEAR(review_dt) < 1998
    OR YEAR(review_dt) > YEAR(GETDATE())
    OR (
        score_clean IS NOT NULL
        AND NOT (
               score_clean IN ('A+','A','A-','B+','B','B-','C+','C','C-','D+','D','D-','F')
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
    );