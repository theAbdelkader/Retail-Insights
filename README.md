# Retail Insights · E-commerce analytics

**Digital Egypt Pioneers Initiative** · AI & Data Science - Microsoft Data Engineer

[دليل التشغيل بالعربي](START_HERE_AR.md) · [Validation results](docs/validation.csv) · [Power BI project](powerbi/Retail.pbip)

This small retail dataset answers three questions. What did order items cost with shipping? How much was paid? What did customers think? Keeping these events separate prevents multi-item orders and split payments from multiplying totals.

![Project roadmap](diagrams/05_project_roadmap.png)

## Run locally

1. Use PostgreSQL 16+, Java 21 and Apache Hop 2.19. Run [CREATE_DATABASE.sql](sql/CREATE_DATABASE.sql) once from pgAdmin on postgres with autocommit. Reserve **retail_insights** exclusively for this project.
2. Register the folder containing project-config.json in Hop. Set DB_PASSWORD in local Hop configuration. Test Retail_PostgreSQL on localhost port 5432 as postgres. Keep secrets outside Git.
3. Run [00_retail_etl.hwf](hop_pipelines/00_retail_etl.hwf) with the local engine. Run only the master. [SETUP_ALL.sql](sql/SETUP_ALL.sql) optionally creates empty objects once in a fresh database. The workflow creates its own objects.
4. Connect to retail_insights. Run [the checks](sql/05_validation/RUN_ALL_TESTS.sql) and [the summary](sql/05_validation/02_summary.sql).
5. Open [Retail.pbip](powerbi/Retail.pbip) in Power BI Desktop with PBIR support, authenticate and refresh. Keep both sibling project folders with the PBIP.

> **Dedicated database required.** A successful publish drops and replaces the cleaned, warehouse and analytics schemas with CASCADE, including dependencies and object grants. Back up any existing data. Build schemas are disposable. Never launch individual loads against a live run.

## How the data moves

![Architecture](diagrams/01_system_architecture.png)

Apache Hop reads seven CSV files directly. JavaScript transforms normalize fields and Filter Rows sends invalid records to cleaned.exceptions. Table Input resolves dimension keys with SELECT and JOIN. Table Output writes every cleaned, dimension and fact row. SQL creates structures, checks data, manages execution status and publishes views. The only explicit INSERT records a run in ops.runs.

![Master workflow](diagrams/03_master_workflow.png)

The workflow uses cleaned_build, warehouse_build and analytics_build for the next snapshot. Each contains transformed records or reporting objects. A single PostgreSQL transaction publishes all three after the checks pass. A failed build leaves the published snapshot available. The unique running status blocks concurrent builds. After a hard crash verify no load is active before using [the failure marker](sql/04_operations/03_failed.sql) and rerunning. Save any failed build diagnostics before retrying.

## Dimensional model

![Three stars](diagrams/02_star_schema.png)

| Table | Grain | Rows |
|---|---|---:|
| dim_customers | Customer including unknown | 10 |
| dim_products | Product including unknown | 10 |
| dim_sellers | Seller including unknown | 7 |
| dim_date | Day from 2025-11-04 through 2026-10-10 | 341 |
| fact_order_items | Order and line number | 7 |
| fact_payments | Order and payment sequence | 7 |
| fact_reviews | Review ID | 3 |

Customer and date dimensions serve all three facts. Payment dates represent purchase dates because the source has no payment timestamp. Reviews use creation dates. Unknown business references resolve to key -1. Surrogate keys belong to one snapshot and may change on reload.

![Cleaning and loading](diagrams/04_data_pipelines.png)

## Source decisions

| File | Read | Accepted | Exceptions |
|---|---:|---:|---:|
| customers | 11 | 9 | 2 |
| products | 10 | 9 | 1 |
| sellers | 6 | 6 | 0 |
| orders | 10 | 8 | 2 |
| order_items | 10 | 8 | 2 |
| order_payments | 9 | 8 | 1 |
| order_reviews | 6 | 3 | 3 |
| **Total** | **62** | **51** | **11** |

- Two unquoted decimal commas shifted CSV columns. The input files quote freight 25,00 on ord_1002 and price R$ 99,90 on p_106. Original bytes are in docs/raw_order_items_v3.csv and docs/raw_products_v3.csv. The empty sellers.csv was omitted. [File counts and hashes](docs/source_counts.json) cover the runnable inputs.
- Keep the first valid key in source order. Reject missing IDs, negative or missing transaction amounts, invalid weights and scores outside 1–5. The second p_102 row has a valid 500 g weight. Missing categories use Unknown. Non-numeric or negative catalog prices and nonpositive installment counts become null.
- Normalize Brazilian postal codes to five digits, state codes to uppercase, city casing, kilograms to grams and Portuguese order statuses to English. Interpret slash dates as day/month/year and Unix seconds as UTC wall time. The accepted year window is 2000–2026 for this exercise. Update the window and baselines before changing datasets.
- The order dated 2099 is rejected. Its two valid child records remain traceable in analytics.vw_unmatched_orders and are excluded from facts. Missing product p_999 and customer c_999 remain visible through unknown dimension members.

## Validation and financial reconciliation

[50 checks](docs/validation.csv) yielded **44 passes, 6 warnings and 0 failures**. Warnings cover 11 rejected records, 2 missing installment counts, 1 unknown product, 1 payment with an unknown customer, 2 excluded child records and 2 unbalanced orders. Warning populations overlap.

| Measure | Observed |
|---|---:|
| Item prices | R$ 3,540.50 |
| Freight | R$ 131.70 |
| Gross item value including freight | R$ 3,672.20 |
| Payments | R$ 3,680.20 |
| Payment minus gross | R$ 8.00 |
| Orders with valid items | 5 |
| Mean review score | 3.33 / 5 |

Four orders reconcile. For ord_1001, R$ 250.50 was paid against R$ 260.50 gross. The canceled ord_1004 has an R$ 18 payment and a missing item price. Both differences remain visible in analytics.vw_reconciliation. Gross includes accepted items regardless of delivery status.

### Execution evidence

Apache Hop 2.19.0 local engine, Java 21 and PostgreSQL 16.2 were tested in Linux with SCRAM authentication. A deliberate R$ 1 price change triggered the analytics gate and left the prior R$ 3,672.20 intact. Two subsequent full loads with restored inputs produced identical validation reports. An attempted second active run was blocked. Empty setup was separately tested.

[Workflow excerpt](docs/workflow_run.txt) · [Failure injection](docs/recovery_test.txt) · [Query plans](docs/query_plans.txt)

Primary and unique keys protect each grain. Foreign-key indexes support dimension filters. ANALYZE refreshes warehouse statistics. Small tables can favor sequential scans. These plans describe the bundled sample only.

## Power BI

The editable project imports three independent analytics views for Sales Overview, Payments Analysis and Customer Reviews. It retains eight original DAX measures and adds Average Installments, excludes customer IDs from the feedback table and uses order date directly for the sales trend. The views are independent, so filters do not propagate across facts.

The view columns and visual field references were checked statically. Desktop opening, refresh, credentials and rendering still require Windows verification. The untouched original PBIX and its historical screenshots live in powerbi/reference. To refresh the original, change the database from DepiMiniProject to retail_insights. Its visuals differ from the editable version.

## Repository guide

| Folder | Contents |
|---|---|
| data/raw | Seven UTF-8 inputs |
| hop_pipelines | Master, 7 cleaning pipelines and 7 warehouse pipelines |
| metadata | Local engines, audit settings and database connection |
| sql | Database, optional setup, schema, indexes, views, run control and validation |
| powerbi | Editable report, semantic model and original reference |
| diagrams | Five separate PNG and scalable SVG diagrams |
| docs | Source evidence, test output and execution plans |
