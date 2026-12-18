EXPLAIN (ANALYZE,BUFFERS) SELECT customer_state,sum(total_order_item_value) FROM analytics.vw_sales_performance GROUP BY customer_state;
EXPLAIN (ANALYZE,BUFFERS) SELECT * FROM warehouse.fact_payments WHERE order_id='ord_1001';
