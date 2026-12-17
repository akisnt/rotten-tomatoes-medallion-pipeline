-- Gold layer: KPI views on top of the Silver star schema

-- KPI 1: number of critic reviews and average review score per year
CREATE OR ALTER VIEW traininguserschema07.gold_kpi_reviews_by_year
AS
SELECT
  d.review_year,
  COUNT(*) AS total_reviews,
  CAST(AVG(f.review_score) AS DECIMAL(10,2)) AS avg_review_score
FROM traininguserschema07.silver_fact_critic_reviews f
JOIN traininguserschema07.silver_dim_review_date d
  ON d.date_key = f.date_key
GROUP BY
  d.review_year;

-- KPI 2: total critic reviews and average critic score per movie
-- (LEFT JOIN keeps movies without any critic review)
CREATE OR ALTER VIEW traininguserschema07.gold_kpi_movie_summary
AS
SELECT
  m.movie_title,
  COUNT(f.review_key) AS total_critic_reviews,
  CAST(AVG(f.review_score) AS DECIMAL(10,2)) AS avg_critic_score
FROM traininguserschema07.silver_dim_movies m
LEFT JOIN traininguserschema07.silver_fact_critic_reviews f
  ON f.rotten_tomatoes_link = m.rotten_tomatoes_link
GROUP BY
  m.movie_title;
