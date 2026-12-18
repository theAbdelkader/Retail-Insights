SELECT
 (SELECT status FROM ops.runs ORDER BY run_id DESC LIMIT 1) AS latest_run,
 (SELECT count(*) FROM warehouse.fact_order_items) AS items,
 (SELECT count(DISTINCT (order_id,order_item_id)) FROM warehouse.fact_order_items) AS unique_items,
 (SELECT count(*) FROM warehouse.fact_payments) AS payments,
 (SELECT count(*) FROM warehouse.fact_reviews) AS reviews,
 (SELECT sum(total_order_item_value) FROM analytics.vw_sales_performance) AS gross_brl,
 (SELECT sum(payment_value) FROM analytics.vw_payment_analysis) AS paid_brl,
 (SELECT sum(difference) FROM analytics.vw_reconciliation) AS net_difference_brl,
 (SELECT count(*) FROM analytics.vw_reconciliation WHERE difference<>0) AS orders_to_review;
