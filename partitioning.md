# Advanced Partitioning Strategies

In modern data engineering, **partitioning** is the physical organization of data to optimize query performance and storage costs. It is distinct from, but complementary to, **incremental modeling**.

---

## 1. Partitioning vs. Incremental Logic

-   **Incremental Logic (dbt)**: Answers the question, *"What data should I process today?"* It uses `is_incremental()` filters to append only new rows.
-   **Partitioning (Backend)**: Answers the question, *"How should I store the data so I can skip irrelevant files later?"* It physically splits the table into segments (usually by date or category).

---

## 2. DuckDB Partitioning Options 🦆

### Native Tables (.duckdb)
DuckDB does **not** use explicit `PARTITION BY` syntax for its internal tables. Instead, it uses **Zone Maps**. 
-   **How it works**: For every "row group" (set of ~120k rows), DuckDB stores the min/max values of every column.
-   **Effect**: When you query `WHERE date = '2024-01-01'`, DuckDB automatically skips all row groups where that date isn't in range. This provides partitioning-like performance without manual configuration.

### External Parquet (Hive Partitioning)
When storing data outside the database (e.g., in S3 or local files), you can use **Hive-style partitioning**:
-   **Structure**: `/data/year=2024/month=12/file.parquet`
-   **dbt Implementation**: Use a `post-hook` to execute a `COPY` command:
    ```sql
    {{ config(post_hook="COPY {{ this }} TO 'path/to/data' (FORMAT PARQUET, PARTITION_BY (year, month))") }}
    ```

### DuckLake: The New Lakehouse Format 🌊
**DuckLake** is a new "lakehouse" format designed for DuckDB. It allows for:
-   **ACID Transactions**: Multiple writers/readers without corruption.
-   **Internal Partitioning**: Unlike raw Parquet, DuckLake manages partition keys in its own metadata catalog.
-   **Performance**: It enables file pruning (skipping) even if the files aren't physically organized into Hive folders.
-   **Schema Evolution**: You can change your partitioning scheme without rewriting all 10 years of historical data.

---

## 3. Snowflake: Clustering Keys ❄️

Snowflake handles partitioning automatically via **Micro-partitions**. However, for massive tables (TB+), you should define a **Clustering Key** to help Snowflake keep related data together.

**dbt Config:**
```sql
{{
  config(
    materialized='incremental',
    cluster_by=['transaction_date', 'customer_id']
  )
}}
```

---

## 4. BigQuery: Native Partitioning 🔍

BigQuery uses explicit partitioning to limit the amount of data scanned (and thus the cost of the query).

**dbt Config:**
```sql
{{
  config(
    materialized='incremental',
    partition_by={
      "field": "transaction_date",
      "data_type": "date",
      "granularity": "day"
    }
  )
}}
```
