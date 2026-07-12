# DBT — Analytics Engineering with dbt on Databricks

A hands-on dbt project that builds a **Medallion (Bronze → Silver → Gold)** analytics pipeline on top of **Databricks**. It models retail sales data and demonstrates the core dbt building blocks: sources, layered models, macros, Jinja, generic & singular tests, seeds, and snapshots.

The dbt project itself lives in [`dbt_firstproject/`](dbt_firstproject/).

---

## Architecture

Raw tables in the `source` schema are progressively refined through three layers, each materialized into its own schema.

```
source schema (raw)                bronze (views)            silver / gold (tables)
──────────────────                 ──────────────            ──────────────────────
fact_sales      ─┐
fact_returns     │                 bronze_sales      ─┐
dim_customer     ├─► source() ───► bronze_returns     ├─► silver_salesinfo  (aggregated sales)
dim_date         │                 bronze_customer    │
dim_product      │                 bronze_product     └─► source_gold_items (deduped items)
dim_store        │                 bronze_date                      │
items           ─┘                 bronze_store                     └─► snapshot: gold_items (SCD2)
                                    bronze_product
```

| Layer  | Schema   | Materialization | Purpose |
|--------|----------|-----------------|---------|
| Bronze | `bronze` | view (per model) | 1:1 passthrough of raw source tables |
| Silver | `silver` | table | Cleansed, joined, business-ready data |
| Gold   | `gold`   | table + snapshot | Curated, deduplicated, history-tracked |

> Layer defaults are set in [`dbt_firstproject/dbt_project.yml`](dbt_firstproject/dbt_project.yml). Bronze models are individually overridden to `view` via [`models/bronze/properties.yml`](dbt_firstproject/models/bronze/properties.yml).

---

## Project structure

```
dbt_firstproject/
├── models/
│   ├── source/sources.yml        # Declares the 7 raw source tables
│   ├── bronze/                    # Raw passthrough views + data tests
│   │   ├── bronze_sales.sql
│   │   ├── bronze_returns.sql
│   │   ├── bronze_customer.sql
│   │   ├── bronze_product.sql
│   │   ├── bronze_date.sql
│   │   ├── bronze_store.sql
│   │   └── properties.yml         # Materialization + column tests
│   ├── silver/
│   │   └── silver_salesinfo.sql   # Sales joined w/ product & customer, aggregated
│   └── gold/
│       └── source_gold_items.sql  # Deduplicated items (ROW_NUMBER)
├── macros/
│   ├── generate_schema_name.sql   # Custom schema naming (dev vs. prod)
│   └── multiply.sql               # Reusable col1 * col2 expression
├── tests/
│   ├── generic/generic_non_negative.sql  # Reusable generic test
│   └── non_negative_test.sql             # Singular test
├── seeds/
│   └── lookup.csv                 # Static customer lookup data
├── snapshots/
│   └── gold_items.yml             # SCD Type 2 snapshot of gold items
├── analyses/                      # Jinja / macro learning exercises (not built)
└── dbt_project.yml
```

---

## Key concepts demonstrated

- **Sources** — [`models/source/sources.yml`](dbt_firstproject/models/source/sources.yml) declares raw tables against the target catalog, referenced via `{{ source('source', 'table') }}`.
- **Layered `ref()` lineage** — silver/gold models build on bronze via `{{ ref(...) }}`.
- **Custom macro** — [`multiply.sql`](dbt_firstproject/macros/multiply.sql) recomputes `gross_amount` in [`silver_salesinfo`](dbt_firstproject/models/silver/silver_salesinfo.sql).
- **Environment-aware schemas** — [`generate_schema_name.sql`](dbt_firstproject/macros/generate_schema_name.sql) drops the prefix in `dev`, keeps `schema_custom` naming elsewhere.
- **Testing**
  - Generic tests: `unique`, `not_null`, `accepted_values` (see [`properties.yml`](dbt_firstproject/models/bronze/properties.yml)).
  - Custom generic test: [`generic_non_negative`](dbt_firstproject/tests/generic/generic_non_negative.sql).
  - Singular test: [`non_negative_test.sql`](dbt_firstproject/tests/non_negative_test.sql).
- **Seeds** — [`lookup.csv`](dbt_firstproject/seeds/lookup.csv) loaded into the `bronze` schema.
- **Snapshots** — [`gold_items.yml`](dbt_firstproject/snapshots/gold_items.yml) tracks history with a timestamp strategy (SCD2).
- **Jinja exercises** — [`analyses/`](dbt_firstproject/analyses/) contains loops, conditionals, variables, and macro/target examples.

---

## Prerequisites

- Python **3.12+**
- A **Databricks** workspace with SQL warehouse access
- A raw `source` schema populated with the tables declared in `sources.yml`

Core dependencies (see [`pyproject.toml`](pyproject.toml) / [`requirements.txt`](requirements.txt)):

- `dbt-core >= 1.11.11`
- `dbt-databricks >= 1.12.1`

---

## Setup

```bash
# Option A: uv (a uv.lock is committed)
uv sync

# Option B: pip
pip install -r requirements.txt
```

### Configure your profile

This project uses the `dbt_firstproject` profile (`profile: 'dbt_firstproject'` in `dbt_project.yml`). Add a matching entry to `~/.dbt/profiles.yml`:

```yaml
dbt_firstproject:
  target: dev
  outputs:
    dev:
      type: databricks
      catalog: <your_catalog>       # exposed as target.catalog in models
      schema: <your_default_schema>
      host: <your-workspace>.cloud.databricks.com
      http_path: /sql/1.0/warehouses/<warehouse_id>
      token: <your_databricks_token>
      threads: 4
```

> Models reference `{{ target.catalog }}`, so make sure `catalog` is set for your Databricks Unity Catalog.

---

## Usage

Run all commands from the `dbt_firstproject/` directory:

```bash
cd dbt_firstproject

dbt debug          # verify connection
dbt deps           # install packages (if any)
dbt seed           # load lookup.csv
dbt run            # build bronze → silver → gold
dbt test           # run generic + singular tests
dbt snapshot       # capture SCD2 history for gold_items
dbt docs generate && dbt docs serve   # browse lineage & docs
```

Useful targeted commands:

```bash
dbt run --select silver_salesinfo      # build one model + upstream refs
dbt build                              # run + test + seed + snapshot in DAG order
dbt run --target prod                  # switch environments (affects schema naming)
```

---

## Notes

- `main.py` is a placeholder from project scaffolding and is not part of the dbt pipeline.
- Models in `analyses/` are compiled but **not** materialized — they exist as Jinja/dbt learning references.
