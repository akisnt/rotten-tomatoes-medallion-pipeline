-- @equals(pipeline().parameters.initSchema, true)

-- @startsWith(pipeline().parameters.fileName, 'movie')

-- LOAD_TO_BRONZE
TRUNCATE TABLE traininguserschema07.bronze_movies_raw;

-- REJECT_INVALID_RECORDS
INSERT INTO traininguserschema07.silver_movies_rejects (
        rotten_tomatoes_link,
        movie_title,
        movie_info,
        critics_consensus,
        content_rating,
        genres,
        directors,
        authors,
        actors,
        original_release_date,
        streaming_release_date,
        runtime,
        production_company,
        tomatometer_status,
        tomatometer_rating,
        tomatometer_count,
        audience_status,
        audience_rating,
        audience_count,
        tomatometer_top_critics_count,
        tomatometer_fresh_critics_count,
        tomatometer_rotten_critics_count,
        reject_reason,
        source_file,
        ingestion_utc
)
SELECT
        rotten_tomatoes_link,
        movie_title,
        movie_info,
        critics_consensus,
        content_rating,
        genres,
        directors,
        authors,
        actors,
        original_release_date,
        streaming_release_date,
        runtime,
        production_company,
        tomatometer_status,
        tomatometer_rating,
        tomatometer_count,
        audience_status,
        audience_rating,
        audience_count,
        tomatometer_top_critics_count,
        tomatometer_fresh_critics_count,
        tomatometer_rotten_critics_count,
        'Missing rotten_tomatoes_link',
        NULL,
        SYSUTCDATETIME()
FROM traininguserschema07.bronze_movies_raw
WHERE rotten_tomatoes_link IS NULL
   OR LTRIM(RTRIM(rotten_tomatoes_link)) = '';

-- LOAD_TO_SILVER 
;WITH base AS (
    SELECT
        LTRIM(RTRIM(rotten_tomatoes_link)) AS rotten_tomatoes_link,
        LTRIM(RTRIM(movie_title)) AS movie_title_clean,
        NULLIF(LTRIM(RTRIM(movie_info)), '') AS movie_info_clean,
        NULLIF(LTRIM(RTRIM(critics_consensus)), '') AS critics_consensus_clean,
        CASE
            WHEN content_rating IS NULL OR LTRIM(RTRIM(content_rating)) = '' THEN 'Unknown'
            ELSE LTRIM(RTRIM(content_rating))
        END AS content_rating_clean,
        NULLIF(LTRIM(RTRIM(genres)), '') AS genres_clean,
        NULLIF(LTRIM(RTRIM(directors)), '') AS directors_clean,
        NULLIF(LTRIM(RTRIM(authors)), '') AS authors_clean,
        NULLIF(LTRIM(RTRIM(actors)), '') AS actors_clean,
        TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(original_release_date)), '')) AS original_release_date_clean,
        TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(streaming_release_date)), '')) AS streaming_release_date_clean,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(runtime)), '')) AS runtime_minutes_clean,
        NULLIF(LTRIM(RTRIM(production_company)), '') AS production_company_clean,
        NULLIF(LTRIM(RTRIM(tomatometer_status)), '') AS tomatometer_status_clean,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(tomatometer_rating)), '')) AS tomatometer_rating_clean,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(tomatometer_count)), '')) AS tomatometer_count_clean,
        NULLIF(LTRIM(RTRIM(audience_status)), '') AS audience_status_clean,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(audience_rating)), '')) AS audience_rating_clean,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(audience_count)), '')) AS audience_count_clean,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(tomatometer_top_critics_count)), '')) AS tomatometer_top_critics_count_clean,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(tomatometer_fresh_critics_count)), '')) AS tomatometer_fresh_critics_count_clean,
        TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(tomatometer_rotten_critics_count)), '')) AS tomatometer_rotten_critics_count_clean,
        ROW_NUMBER() OVER (
            PARTITION BY LTRIM(RTRIM(rotten_tomatoes_link))
            ORDER BY (SELECT NULL)
        ) AS rn
    FROM traininguserschema07.bronze_movies_raw b
    WHERE b.rotten_tomatoes_link IS NOT NULL
      AND LTRIM(RTRIM(b.rotten_tomatoes_link)) <> ''
      AND b.movie_title IS NOT NULL
      AND LTRIM(RTRIM(b.movie_title)) <> ''
      AND NOT EXISTS (
            SELECT 1
            FROM traininguserschema07.silver_movies_rejects r
            WHERE LTRIM(RTRIM(r.rotten_tomatoes_link)) = LTRIM(RTRIM(b.rotten_tomatoes_link))
      )
),
dedup AS (
    SELECT *
    FROM base
    WHERE rn = 1
)
MERGE traininguserschema07.silver_dim_movies AS tgt
USING dedup AS src
    ON tgt.rotten_tomatoes_link = src.rotten_tomatoes_link
WHEN MATCHED THEN
    UPDATE SET
        tgt.movie_title = src.movie_title_clean,
        tgt.movie_info = src.movie_info_clean,
        tgt.critics_consensus = src.critics_consensus_clean,
        tgt.content_rating = src.content_rating_clean,
        tgt.genres = src.genres_clean,
        tgt.directors = src.directors_clean,
        tgt.authors = src.authors_clean,
        tgt.actors = src.actors_clean,
        tgt.original_release_date = src.original_release_date_clean,
        tgt.streaming_release_date = src.streaming_release_date_clean,
        tgt.runtime_minutes = src.runtime_minutes_clean,
        tgt.production_company = src.production_company_clean,
        tgt.tomatometer_status = src.tomatometer_status_clean,
        tgt.tomatometer_rating = src.tomatometer_rating_clean,
        tgt.tomatometer_count = src.tomatometer_count_clean,
        tgt.audience_status = src.audience_status_clean,
        tgt.audience_rating = src.audience_rating_clean,
        tgt.audience_count = src.audience_count_clean,
        tgt.tomatometer_top_critics_count = src.tomatometer_top_critics_count_clean,
        tgt.tomatometer_fresh_critics_count = src.tomatometer_fresh_critics_count_clean,
        tgt.tomatometer_rotten_critics_count = src.tomatometer_rotten_critics_count_clean,
        tgt.load_utc = SYSUTCDATETIME()
WHEN NOT MATCHED THEN
    INSERT (
        rotten_tomatoes_link,
        movie_title,
        movie_info,
        critics_consensus,
        content_rating,
        genres,
        directors,
        authors,
        actors,
        original_release_date,
        streaming_release_date,
        runtime_minutes,
        production_company,
        tomatometer_status,
        tomatometer_rating,
        tomatometer_count,
        audience_status,
        audience_rating,
        audience_count,
        tomatometer_top_critics_count,
        tomatometer_fresh_critics_count,
        tomatometer_rotten_critics_count,
        load_utc
    )
    VALUES (
        src.rotten_tomatoes_link,
        src.movie_title_clean,
        src.movie_info_clean,
        src.critics_consensus_clean,
        src.content_rating_clean,
        src.genres_clean,
        src.directors_clean,
        src.authors_clean,
        src.actors_clean,
        src.original_release_date_clean,
        src.streaming_release_date_clean,
        src.runtime_minutes_clean,
        src.production_company_clean,
        src.tomatometer_status_clean,
        src.tomatometer_rating_clean,
        src.tomatometer_count_clean,
        src.audience_status_clean,
        src.audience_rating_clean,
        src.audience_count_clean,
        src.tomatometer_top_critics_count_clean,
        src.tomatometer_fresh_critics_count_clean,
        src.tomatometer_rotten_critics_count_clean,
        SYSUTCDATETIME());
