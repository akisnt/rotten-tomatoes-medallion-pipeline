CREATE OR ALTER PROCEDURE traininguserschema07.sp_init_movies_schema
AS
BEGIN
    SET NOCOUNT ON;

    DROP TABLE IF EXISTS traininguserschema07.silver_fact_critic_reviews;

    DROP TABLE IF EXISTS traininguserschema07.silver_dim_publisher;
    DROP TABLE IF EXISTS traininguserschema07.silver_dim_critic;
    DROP TABLE IF EXISTS traininguserschema07.silver_dim_review_date;

    DROP TABLE IF EXISTS traininguserschema07.silver_critic_reviews_rejects;

    DROP TABLE IF EXISTS traininguserschema07.silver_movies_rejects;
    DROP TABLE IF EXISTS traininguserschema07.silver_dim_movies;

    DROP TABLE IF EXISTS traininguserschema07.bronze_critic_reviews_raw;
    DROP TABLE IF EXISTS traininguserschema07.bronze_movies_raw;


    IF OBJECT_ID('traininguserschema07.bronze_movies_raw', 'U') IS NULL
    BEGIN
        CREATE TABLE traininguserschema07.bronze_movies_raw (
            rotten_tomatoes_link NVARCHAR(255) NULL,
            movie_title NVARCHAR(300) NULL,
            movie_info NVARCHAR(MAX) NULL,
            critics_consensus NVARCHAR(MAX) NULL,
            content_rating NVARCHAR(50) NULL,
            genres NVARCHAR(500) NULL,
            directors NVARCHAR(MAX) NULL,
            authors NVARCHAR(MAX) NULL,
            actors NVARCHAR(MAX) NULL,
            original_release_date NVARCHAR(50) NULL,
            streaming_release_date NVARCHAR(50) NULL,
            runtime NVARCHAR(20) NULL,
            production_company NVARCHAR(500) NULL,
            tomatometer_status NVARCHAR(50) NULL,
            tomatometer_rating NVARCHAR(50) NULL,
            tomatometer_count NVARCHAR(50) NULL,
            audience_status NVARCHAR(50) NULL,
            audience_rating NVARCHAR(50) NULL,
            audience_count NVARCHAR(50) NULL,
            tomatometer_top_critics_count NVARCHAR(50) NULL,
            tomatometer_fresh_critics_count NVARCHAR(50) NULL,
            tomatometer_rotten_critics_count NVARCHAR(50) NULL
        );
    END;

    IF OBJECT_ID('traininguserschema07.silver_dim_movies', 'U') IS NULL
    BEGIN
        CREATE TABLE traininguserschema07.silver_dim_movies (
            rotten_tomatoes_link NVARCHAR(255) NOT NULL PRIMARY KEY,
            movie_title NVARCHAR(300) NOT NULL,
            movie_info NVARCHAR(MAX) NULL,
            critics_consensus NVARCHAR(MAX) NULL,
            content_rating NVARCHAR(50) NULL,
            genres NVARCHAR(500) NULL,
            directors NVARCHAR(MAX) NULL,
            authors NVARCHAR(MAX) NULL,
            actors NVARCHAR(MAX) NULL,
            original_release_date DATE NULL,
            streaming_release_date DATE NULL,
            runtime_minutes INT NULL,
            production_company NVARCHAR(500) NULL,
            tomatometer_status NVARCHAR(50) NULL,
            tomatometer_rating INT NULL,
            tomatometer_count INT NULL,
            audience_status NVARCHAR(50) NULL,
            audience_rating INT NULL,
            audience_count INT NULL,
            tomatometer_top_critics_count INT NULL,
            tomatometer_fresh_critics_count INT NULL,
            tomatometer_rotten_critics_count INT NULL,
            load_utc DATETIME2(3) NOT NULL
                CONSTRAINT DF_silver_movies_load DEFAULT SYSUTCDATETIME()
        );
    END;

    IF OBJECT_ID('traininguserschema07.silver_movies_rejects', 'U') IS NULL
    BEGIN
        CREATE TABLE traininguserschema07.silver_movies_rejects (
            reject_id BIGINT IDENTITY(1,1) PRIMARY KEY,
            rotten_tomatoes_link NVARCHAR(255) NULL,
            movie_title NVARCHAR(300) NULL,
            movie_info NVARCHAR(MAX) NULL,
            critics_consensus NVARCHAR(MAX) NULL,
            content_rating NVARCHAR(50) NULL,
            genres NVARCHAR(500) NULL,
            directors NVARCHAR(MAX) NULL,
            authors NVARCHAR(MAX) NULL,
            actors NVARCHAR(MAX) NULL,
            original_release_date NVARCHAR(50) NULL,
            streaming_release_date NVARCHAR(50) NULL,
            runtime NVARCHAR(20) NULL,
            production_company NVARCHAR(500) NULL,
            tomatometer_status NVARCHAR(50) NULL,
            tomatometer_rating NVARCHAR(50) NULL,
            tomatometer_count NVARCHAR(50) NULL,
            audience_status NVARCHAR(50) NULL,
            audience_rating NVARCHAR(50) NULL,
            audience_count NVARCHAR(50) NULL,
            tomatometer_top_critics_count NVARCHAR(50) NULL,
            tomatometer_fresh_critics_count NVARCHAR(50) NULL,
            tomatometer_rotten_critics_count NVARCHAR(50) NULL,

            reject_reason NVARCHAR(200) NOT NULL,
            source_file NVARCHAR(260) NULL,
            ingestion_utc DATETIME2(3) NULL,
            rejected_utc DATETIME2(3) NOT NULL
                CONSTRAINT DF_silver_movies_rejects_utc DEFAULT SYSUTCDATETIME()
        );
    END;
                    

    IF OBJECT_ID('traininguserschema07.bronze_critic_reviews_raw', 'U') IS NULL
    BEGIN
        CREATE TABLE traininguserschema07.bronze_critic_reviews_raw (
            rotten_tomatoes_link NVARCHAR(255) NULL,
            critic_name NVARCHAR(255) NULL,
            top_critic NVARCHAR(20) NULL,
            publisher_name NVARCHAR(255) NULL,
            review_type NVARCHAR(50) NULL,
            review_score NVARCHAR(50) NULL,
            review_date NVARCHAR(50) NULL,
            review_content NVARCHAR(MAX) NULL
        );
    END;

    IF OBJECT_ID('traininguserschema07.silver_critic_reviews_rejects', 'U') IS NULL
    BEGIN
        CREATE TABLE traininguserschema07.silver_critic_reviews_rejects (
            reject_id BIGINT IDENTITY(1,1) PRIMARY KEY,
            rotten_tomatoes_link NVARCHAR(255) NULL,
            critic_name NVARCHAR(255) NULL,
            top_critic NVARCHAR(20) NULL,
            publisher_name NVARCHAR(255) NULL,
            review_type NVARCHAR(50) NULL,
            review_score NVARCHAR(50) NULL,
            review_date NVARCHAR(50) NULL,
            review_content NVARCHAR(MAX) NULL,
            reject_reason NVARCHAR(200) NOT NULL,
            source_file NVARCHAR(260) NULL,
            ingestion_utc DATETIME2(3) NULL,
            rejected_utc DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME()
        );
    END;

    IF OBJECT_ID('traininguserschema07.silver_dim_publisher', 'U') IS NULL
    BEGIN
        CREATE TABLE traininguserschema07.silver_dim_publisher (
            publisher_key INT IDENTITY(1,1) PRIMARY KEY,
            publisher_name NVARCHAR(255) NOT NULL
        );
    END;

    IF OBJECT_ID('traininguserschema07.silver_dim_critic', 'U') IS NULL
    BEGIN
        CREATE TABLE traininguserschema07.silver_dim_critic (
            critic_key INT IDENTITY(1,1) PRIMARY KEY,
            critic_name NVARCHAR(255) NOT NULL,
            top_critic NVARCHAR(50) NULL
        );
    END;

    IF OBJECT_ID('traininguserschema07.silver_dim_review_date', 'U') IS NULL
    BEGIN
        CREATE TABLE traininguserschema07.silver_dim_review_date (
            date_key INT PRIMARY KEY,
            full_date DATE NOT NULL,
            review_year INT NOT NULL,
            review_month INT NOT NULL,
            review_month_name VARCHAR(20) NOT NULL,
            review_quarter INT NOT NULL,
            review_day INT NOT NULL,
            review_weekday INT NOT NULL,
            review_weekday_name VARCHAR(20) NOT NULL
        );
    END;

    IF OBJECT_ID('traininguserschema07.silver_fact_critic_reviews', 'U') IS NULL
    BEGIN
        CREATE TABLE traininguserschema07.silver_fact_critic_reviews (
            review_key INT IDENTITY(1,1) PRIMARY KEY,
            rotten_tomatoes_link NVARCHAR(255) NOT NULL,
            publisher_key INT NOT NULL,
            critic_key INT NOT NULL,
            date_key INT NOT NULL,
            review_type NVARCHAR(50) NULL,
			review_score DECIMAL(10,2) NULL,
            review_content NVARCHAR(MAX) NULL,
            load_utc DATETIME2(3) NOT NULL DEFAULT SYSUTCDATETIME(),

            CONSTRAINT FK_fact_reviews_publisher
                FOREIGN KEY (publisher_key)
                REFERENCES traininguserschema07.silver_dim_publisher(publisher_key),

            CONSTRAINT FK_fact_reviews_critic
                FOREIGN KEY (critic_key)
                REFERENCES traininguserschema07.silver_dim_critic(critic_key),

            CONSTRAINT FK_fact_reviews_date
                FOREIGN KEY (date_key)
                REFERENCES traininguserschema07.silver_dim_review_date(date_key)
        );
    END;

END;
EXEC traininguserschema07.sp_init_movies_schema;