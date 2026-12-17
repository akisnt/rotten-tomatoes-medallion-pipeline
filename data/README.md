# Data

The input data is **not** included in this repository. `rotten_tomatoes_critic_reviews.csv` is about 226 MB, which is above the 100 MB per-file limit of GitHub.

## Download

Dataset: [Rotten Tomatoes movies and critic reviews dataset](https://www.kaggle.com/datasets/stefanoleone992/rotten-tomatoes-movies-and-critic-reviews-dataset) by Stefano Leone on Kaggle (license shown on Kaggle: CC0: Public Domain). The data was scraped from Rotten Tomatoes.

Files used in this project:

| File | Used for |
|---|---|
| `rotten_tomatoes_movies.csv` | `bronze_movies_raw` |
| `rotten_tomatoes_critic_reviews.csv` | `bronze_critic_reviews_raw` |

Upload both files to the Blob Storage container `rotten-tomatoes-raw-data` before running the pipelines (see the main README).
