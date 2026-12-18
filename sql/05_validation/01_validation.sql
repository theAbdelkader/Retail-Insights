SELECT * FROM ops.runs ORDER BY run_id DESC LIMIT 10;
SELECT * FROM cleaned.exceptions ORDER BY source_name,record_id;
SELECT * FROM analytics.vw_unmatched_orders;
SELECT * FROM analytics.vw_reconciliation ORDER BY order_id;
SELECT (SELECT count(*) FROM warehouse.fact_order_items) AS items,
 (SELECT sum(total_order_item_value) FROM analytics.vw_sales_performance) AS gross_brl,
 (SELECT sum(payment_value) FROM warehouse.fact_payments) AS payments_brl,
 (SELECT count(*) FROM warehouse.fact_reviews) AS reviews;
