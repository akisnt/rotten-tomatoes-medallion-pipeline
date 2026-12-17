# Rotten Tomatoes Medallion Pipeline (Azure Data Factory and SQL)

An end-to-end data engineering pipeline built with **Azure Data Factory**, **Azure Blob Storage** and **Azure SQL**, following the **Medallion Architecture** (Bronze, Silver, Gold). It ingests the Rotten Tomatoes movies and critic reviews datasets, validates and cleans them, loads a **star schema**, and exposes **KPI views** for analytics.

Project for the course *Business Intelligence and Data Engineering*, MSc in Business Analytics, Athens University of Economics and Business (AUEB). The Azure environment was provided by Satori Analytics as part of the course labs.

## Architecture

```
 CSV files (Blob Storage)
        |
        |  Copy Data (ADF)
        v
 BRONZE   raw tables, no transformation
          bronze_movies_raw, bronze_critic_reviews_raw
        |
        |  validation + cleansing (T-SQL scripts, stored procedures)
        v
 SILVER   typed, deduplicated, validated data
          silver_dim_movies
          silver_fact_critic_reviews  +  dim_critic, dim_publisher, dim_review_date
          silver_movies_rejects, silver_critic_reviews_rejects
        |
        |  aggregation views
        v
 GOLD     gold_kpi_reviews_by_year, gold_kpi_movie_summary
```

## What each layer does

### Bronze
Raw CSV data is copied from Blob Storage into SQL tables exactly as it is. All columns are kept as text, so no record is lost at ingestion. The movies Bronze table is truncated before each load, so reruns start from a clean state.

### Silver
**Movies**
- Records without a `rotten_tomatoes_link` are written to `silver_movies_rejects`, with a reject reason and an ingestion timestamp.
- Text is trimmed, empty strings become `NULL`, a missing content rating becomes `Unknown`, and dates and numbers are converted to proper types (`TRY_CONVERT`).
- Duplicate movies are removed with `ROW_NUMBER()`, keeping one row per `rotten_tomatoes_link`.
- Clean data is loaded into `silver_dim_movies` with a `MERGE`, so a rerun updates existing rows and inserts new ones.

**Critic reviews**
- A review is rejected (and stored in `silver_critic_reviews_rejects` with the reason) when:
  - the movie link is missing,
  - the critic name is missing,
  - the review date is missing or invalid,
  - the review date is before 1998 (Rotten Tomatoes was founded in 1998) or in the future,
  - the review score does not follow an accepted format.
- Accepted score formats are letter grades (A+ to F), numeric values from 0 to 100, and fractions such as `3/5` or `7.5/10` that normalise to a valid 0 to 100 scale. A missing score is accepted, because it does not affect the aggregations.
- All valid scores are normalised to a common **0 to 100 scale** (for example `3/5` becomes 60, and letter grades are mapped to fixed values such as A = 95 and B = 80).
- Valid rows are loaded into a **star schema**: the fact table `silver_fact_critic_reviews` references `silver_dim_critic`, `silver_dim_publisher` and `silver_dim_review_date` through surrogate keys. Loading is idempotent: rows already in the fact table are not inserted again.

### Gold
Two KPI views, built on the Silver layer:

| View | Content |
|---|---|
| `gold_kpi_reviews_by_year` | total number of critic reviews and average review score per year |
| `gold_kpi_movie_summary` | total critic reviews and average critic score per movie (a `LEFT JOIN` keeps movies without reviews) |

Example query:

```sql
SELECT *
FROM traininguserschema07.gold_kpi_movie_summary
WHERE movie_title = 'The Dark Knight';
```

## Azure Data Factory pipelines

| Pipeline | Steps |
|---|---|
| Movies pipeline | Copy Data (Blob to `bronze_movies_raw`), Script (reject invalid records), Script (clean and load Silver) |
| Critic reviews pipeline | Copy Data (Blob to `bronze_critic_reviews_raw`), Script (reject invalid records), Stored Procedure `sp_load_critic_reviews_silver` |
| Gold pipeline | Two Script activities that create the KPI views |

Linked services: one Azure Blob Storage service (raw files) and one SQL Server service (warehouse). Details and screenshots are in the report.

## Repository structure

```
rotten-tomatoes-medallion-pipeline/
├── README.md
├── sql/
│   ├── 01_init_movies_schema.sql              # stored procedure: drops and creates all Bronze and Silver tables
│   ├── 02_silver_movies_load.sql              # movies: reject, clean, deduplicate, MERGE into Silver
│   ├── 03_silver_critic_reviews_rejects.sql   # critic reviews: validation and reject table
│   ├── 04_silver_load_critic_reviews.sql      # stored procedure: dimensions and fact table
│   └── 05_gold_kpi_views.sql                  # Gold KPI views
├── report/
│   └── Azure_Data_Engineering_Report.pdf      # full write-up with screenshots
└── data/
    └── README.md                              # how to download the dataset
```

The scripts `02` and `03` are the contents of ADF Script activities. The comment lines at the top of `02` record the ADF pipeline conditions that control when the script runs (the `initSchema` and `fileName` parameters).

## How to reproduce

1. Create an Azure Blob Storage container (the project uses `rotten-tomatoes-raw-data`) and upload the two CSV files (see `data/README.md`).
2. In Azure SQL, run `sql/01_init_movies_schema.sql` to create the Bronze and Silver tables.
3. In Azure Data Factory create the two linked services, the datasets for the CSV files and the SQL tables, and the pipelines described above, pasting in the scripts from `sql/`.
4. Run the movies pipeline, then the critic reviews pipeline, then the Gold pipeline.
5. Query the KPI views.

The SQL scripts use the schema `traininguserschema07`, which is the schema from the course lab environment. Replace it with your own schema name (find and replace) before running them.

## Data and attribution

Data: [Rotten Tomatoes movies and critic reviews dataset](https://www.kaggle.com/datasets/stefanoleone992/rotten-tomatoes-movies-and-critic-reviews-dataset) by Stefano Leone on Kaggle, scraped from Rotten Tomatoes (license shown on Kaggle: CC0: Public Domain). The data files are not included in this repository because of their size.

## Tools

Azure Data Factory, Azure Blob Storage, Azure SQL, T-SQL, DBeaver.
