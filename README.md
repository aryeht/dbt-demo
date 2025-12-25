# DBT for Fintech: A Pythonista's Guide to ELT

And now for something completely different. 🐍

If you've been building ETLs in pure Python, you've probably felt the pain of managing complex SQL transformations, schema migrations, and data lineage. Enter **DBT** (Data Build Tool), the framework that brings software engineering best practices to the SQL world.

This project is a complete demonstration of DBT using **DuckDB** as a backend, tailored for a fintech use case: tracking customer accounts and daily balances.

DBT is quite unique. It shines with ELTs as opposed to ETLs but how ?

 > dbt’s only function is to take code, compile it to SQL, and then run against your database.

DBT compiler: takes JINJA templates of SQL statements and generates RAW SQL for the target data warehouse

DBT runner: Execute the generated SQL above on selected DB server

It is intersting to note here that the approach selected by DBT is SQL centric. We are not using an ORM here and Python code to represent DB queries. We are using plain old SQL. DBT will translate those templates to SQL statements for the DB backend used when the templates are rendered. This looks like the revenge of SQL in the Object/Relational mismatch! If you have been using ORMs, prepare to review SQL concepts and rediscover the power of SQL!


---

## Why DBT? (The Pythonista's POV)

Think of DBT as the **Django ORM** or **Pydantic** for your data warehouse, but instead of mapping objects to rows, it maps **SELECT** statements to **Tables** and **Views**. It treats your SQL like code: version-controlled, modular, and testable.

### The Origin Story 🐣
dbt was born at **RJMetrics** in 2016 (later becoming Fishtown Analytics). The founders realized that the "T" in ETL was a mess of unversioned scripts. They created dbt to bring "software engineering to anyone who knows SQL."

### Get ready to learn more SQL

 * CTEs (Common Table Expressions - Ephemeral views)
 * UDFs (User defined functions in any language)
 * Aggregations OVER WINDOW functions, ...


### Recent News: The "Consolidation" Era 🗞️
The data world changed significantly in 2025:
- **The Fivetran Merger**: In October 2025, **Fivetran** (the leader in data ingestion) merged with **dbt Labs** in a massive $600M ARR deal. This creates a "unified data plane" that handles data from the source database all the way to the finished transformation.
- **SQLMesh Acquisition**: Shortly before the merger, Fivetran acquired **SQLMesh** (dbt's biggest modern competitor). This means the future of data transformation is now centralized under one roof, though both dbt and SQLMesh open-source cores remain actively maintained.

### DBT's Under-the-Hood Implementation ⚙️

DBT is a **Python-based CLI tool**. Its implementation relies on several key libraries that handle the heavy lifting:
- **Jinja2**: The heart of dbt. It allows you to write dynamic SQL with loops, if-statements, and macros.
- **NetworkX**: Used to construct the **DAG** (Directed Acyclic Graph). This library manages the dependencies and determines the optimal build order.
- **Agate**: A data analysis library used for handling seed data and internal metadata.
- **Sqlparse**: For formatting and manipulating SQL strings.

**How does it store metadata?**
Everything dbt knows about your project is stored in the `target/` directory. Specifically:
- `manifest.json`: A massive JSON file containing every node (model, test, macro) and its dependencies. This is what powers the lineage graph.
- `catalog.json`: Stores physical metadata from the database (column types, sizes) after a run.

### Project Conventions: Folder Structure 📁
DBT expects a specific layout to function correctly:
- `models/`: The SQL transformation logic (the bulk of your work).
- `seeds/`: CSV files that dbt can load as tables (useful for static lookup data).
- `snapshots/`: Specialized models for tracking historical changes (SCD Type 2).
- `macros/`: Reusable SQL snippets, effectively "Python functions for SQL".
- `tests/`: Data quality checks (schema tests and unit tests).
- `analyses/`: SQL queries that don't need to be materialized as tables.

---

## Data Models: The Heart of the Project

In DBT, a model is just a `.sql` file with a `SELECT` statement. No `CREATE TABLE` boilerplate allowed!

### The Role of YAML Configuration 📝
To make your models robust, we use two critical YAML types:
1. **`sources.yml`**: Defines the "landing zone." It points to raw tables that exist *outside* of dbt's control. This allows dbt to track where data enters the system.
2. **`schema.yml`**: Where the "contract" lives. You use this to add descriptions to columns and define **Generic Tests** (like `unique` or `not_null`).

### Architecture: From Staging to Marts �️
We follow the **Medallion Architecture** (also known as the Staging/Marts pattern):
- **Staging (Bronze/Silver)**: These are your "Clean Rooms." We take raw source data and perform basic renaming, type casting, and filtering. They are usually materialized as **Views** to keep things lightweight.
- **Marts (Gold/Platinum)**: Business-ready logic. This is where you join disparate staging models to create **Facts** and **Dimensions** that are ready for BI tools.

### `ref()` vs `source()`: The Lineage Keywords 🔗
As summarized in [this SO answer](https://stackoverflow.com/questions/73784913/dbt-ref-vs-source):
- **`{{ source('name', 'table') }}`**: Used for raw data. It says "look at a table that dbt didn't create."
- **`{{ ref('model_name') }}`**: Used for internal dependencies. It says "look at another dbt model." **Crucial:** Using `ref` is what allows dbt to build the lineage graph and ensure Model A finishes before Model B starts.

---

### 1. Staging Models (`stg_`) 🏗️
Located in `models/staging/`.
- `stg_transactions`: Renames timestamps and cleans transaction records.
- `stg_accounts`: Standardizes account statuses.

### 2. Marts: Fact Transactions (`fct_transactions`) 💸
**What is a "Fact"?**
In dimensional modeling, a **Fact** Table stores quantitative information (measures) about business processes.
- **Pythonista Note:** We use a Custom Macro `convert_to_usd` here. It’s like a shared utility function you can call inside your SQL.

### 3. Marts: Daily Balances (`fct_daily_balances`) 📈
This is an **Incremental Model**. 

**Efficient Data Loading (10+ Years)** 🗓️
To manage large historical datasets effectively, we use **Incremental Loading** combined with **Partitioning**. For a deep dive into how this works on DuckDB vs. Snowflake vs. BigQuery, and information on the new **DuckLake** format, see our:

👉 **[Advanced Partitioning Guide](partitioning.md)**

**Production Readiness:** Incremental materialization in DuckDB is now **Production Ready**. It supports strategies like `delete+insert` to update only the necessary rows, making it suitable for high-volume fintech pipelines.

### 4. Account Snapshots (`dim_accounts_snapshot`) 📸
**SCD Type 2 (Slowly Changing Dimensions)**
In fintech, names and statuses change. If a customer moves from `Active` to `Suspended`, a simple update loses the history. **SCD Type 2** adds "valid from" and "valid to" columns to track every state change over time.

**How DBT Snapshots handle it:**
DBT automates this complex logic. When you run `dbt snapshot`, dbt compares the current data with the last snapshot. If a row changed, it:
1. "Expires" the old row by setting `dbt_valid_to` to the current time.
2. Inserts a new row with the new data and `dbt_valid_to = NULL`.
It’s like "Git for your rows."

---

## The DBT Ecosystem

### Data Lineage: The Map of the World 🗺️
DBT builds a **DAG** (Directed Acyclic Graph) of your models. 
- **How to see it?** Run `uv run dbt docs generate` and `uv run dbt docs serve`. 
- **Visualization:** It provides a node-based graph showing exactly how data flows from `raw_transactions` -> `stg_transactions` -> `fct_transactions`. If a column breaks, you know exactly what’s downstream.

### Unit Testing: Mock it till you make it 🧪
Following the blog post, we use the `dbt-unit-testing` package.
- In `tests/unit/test_fct_transactions.sql`, we **mock** the input staging models with dummy SQL data and assert the results. It’s just like `pytest` with mocks!

---

## Technical Appendix: Managing Evolution 🧬

### 1. How DBT handles Schema Changes
When your data evolves (e.g., you add a column to a CSV seed or a source table), dbt provides several ways to handle the downstream impact:

#### Seeds
If you add columns to a seed file (like `seeds/raw_promotions.csv`), dbt will automatically detect the new columns during the next `dbt seed` run and update the table definition. However, if you *remove* columns, dbt might require a `--full-refresh` to physically drop the columns from the database.

#### Models (Incremental)
When you add a new column to the SQL definition of an incremental model, dbt's behavior depends on the `on_schema_change` config. 

**CRITICAL NOTE**: By default, dbt uses `ignore`. This means if you add `new_column` to your SQL, **it will NOT appear in your database table** until you run a `--full-refresh`.

To handle this automatically, use one of these settings:
- **`append_new_columns`**: dbt will run an `ALTER TABLE ... ADD COLUMN` behind the scenes.
    - **Pros**: Your new data will have the new column.
    - **Warning**: Historical rows already in the table will have `NULL` values for this new column. dbt does **not** retroactively calculate values for old rows during an incremental run.
- **`sync_all_columns`**: Adds new columns AND removes columns no longer in the SQL.
- **`fail`**: Hard-stop if the SQL doesn't match the existing table.

**How to backfill?**
If you need the new column to be populated for 10 years of historical data, you have two choices:
1. Run `dbt run --select my_model --full-refresh` (rebuilds the whole table).
2. Manually run an `UPDATE` statement in your DB to backfill the `NULL`s.

### 2. Incremental Update Strategies
Not all databases handle "upserts" the same way. DBT abstracts this via `incremental_strategy`:

| Strategy | Behavior | Best for... |
| :--- | :--- | :--- |
| **`append`** | Just runs `INSERT`. Fast, but can cause duplicates if not careful. | Logging, immutable events. |
| **`merge`** | Uses the SQL `MERGE` statement. Updates existing rows and inserts new ones. | Snowflake, BigQuery, Databricks. |
| **`delete+insert`** | First deletes the "new" keys from the target, then inserts them. | DuckDB, Postgres, Redshift. |

**Example Config:**
```sql
{{ config(
    materialized='incremental',
    unique_key='transaction_id',
    incremental_strategy='delete+insert',
    on_schema_change='append_new_columns'
) }}
```


## Quick Start

1. **Setup:** Install `uv` if you haven't already.
2. **Install:** `uv sync`
3. **DBT Deps:** `uv run dbt deps` (Installs dbt packages)
4. **Seed:** `uv run dbt seed` (Loads CSVs into DuckDB)
5. **Run:** `uv run dbt run`
6. **Snapshot:** `uv run dbt snapshot`
7. **Test:** `uv run dbt test`
8. **Docs:** `uv run dbt docs generate && uv run dbt docs serve`

---

## DBT Materialization Strategies 🛠️

Materializations are strategies for persisting dbt models in your warehouse. You can set these in your `dbt_project.yml` or at the top of a specific `.sql` file.

| Strategy | DB Object | Use Case | Performance Trade-off |
| :--- | :--- | :--- | :--- |
| **`view`** | `VIEW` | Light transformations, upstream models. | **Fast to build**, slower to query (logic runs every time). |
| **`table`** | `TABLE` | Complex logic, core marts, models used by BI. | **Slower to build** (full rewrite), fastest to query. |
| **`incremental`** | `TABLE` | Fact tables with years of history. | **Fastest to build** (only new rows), fast to query. |
| **`ephemeral`** | `CTE` | Intermediate cleanup, internal project logic. | **No DB object created**. Inlined into downstream SQL. |
| **`materialized_view`**| `MAT VIEW`| Real-time analytics on fast-changing data. | **Managed by the DB**. Storage cost + background refresh compute. |

---

## Glossary of Terms 📖

| Term | Definition |
| :--- | :--- |
| **SQL View** | A "virtual" table. The SQL is executed every time you query it. **Lightweight on storage**, but **heavy on read compute**. |
| **SQL Table** | A "physical" table. Data is written to disk. **Heavy on storage**, but **light on read compute**. |
| **SQL Materialized View** | A pre-computed result set stored physically. **Heavy on storage** (like a table) and uses background **refresh compute**, but makes reads extremely fast. |
| **Materialized in dbt** | dbt's configuration to decide if a model should be a table or view in the DB. Defined via `materialized='table'` or `'view'`. |
| **Data Lake** | A raw storage bin (like S3/GCS) containing unstructured or semi-structured files (JSON, CSV, Parquet). |
| **Data Warehouse** | A highly structured, optimized database (Snowflake, BigQuery) designed for fast analytics. |
| **Lakehouse** | A modern hybrid. It uses Data Lake storage (cheap files) but adds a metadata layer to provide Warehouse features like ACID and Schema enforcement (e.g., DuckLake, Iceberg). |
| **DAG** | Directed Acyclic Graph. The dependency map showing how data flows from sources to final models. |
| **SCD Type 2** | Slowly Changing Dimension. A design pattern that tracks historical changes by adding "valid_from" and "valid_to" columns to rows. |
