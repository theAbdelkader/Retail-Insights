DO $$ DECLARE problems text; BEGIN
 SELECT string_agg(test, ', ') INTO problems FROM (
SELECT 'analytics_build' AS layer, 'Sales total' AS test, (SELECT sum(total_order_item_value) FROM analytics_build.vw_sales_performance)::numeric AS actual, 3672.2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics_build' AS layer, 'Payment total' AS test, (SELECT sum(payment_value) FROM analytics_build.vw_payment_analysis)::numeric AS actual, 3680.2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics_build' AS layer, 'Review score sum' AS test, (SELECT sum(review_score) FROM analytics_build.vw_customer_reviews)::numeric AS actual, 10::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics_build' AS layer, 'Orders with items' AS test, (SELECT count(DISTINCT order_id) FROM analytics_build.vw_sales_performance)::numeric AS actual, 5::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics_build' AS layer, 'Excluded child rows' AS test, (SELECT count(*) FROM analytics_build.vw_unmatched_orders)::numeric AS actual, 0::numeric AS expected, 'WARN' AS severity
UNION ALL
SELECT 'analytics_build' AS layer, 'Unbalanced orders' AS test, (SELECT count(*) FROM analytics_build.vw_reconciliation WHERE difference<>0)::numeric AS actual, 0::numeric AS expected, 'WARN' AS severity
UNION ALL
SELECT 'analytics_build' AS layer, 'Matched orders' AS test, (SELECT count(*) FROM analytics_build.vw_reconciliation WHERE difference=0)::numeric AS actual, 4::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics_build' AS layer, 'Order 1001 shortfall' AS test, (SELECT difference FROM analytics_build.vw_reconciliation WHERE order_id='ord_1001')::numeric AS actual, -10::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics_build' AS layer, 'Order 1004 payment' AS test, (SELECT difference FROM analytics_build.vw_reconciliation WHERE order_id='ord_1004')::numeric AS actual, 18::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics_build' AS layer, 'Excluded rows baseline' AS test, (SELECT count(*) FROM analytics_build.vw_unmatched_orders)::numeric AS actual, 2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'analytics_build' AS layer, 'Net payment difference' AS test, (SELECT sum(difference) FROM analytics_build.vw_reconciliation)::numeric AS actual, 8::numeric AS expected, 'FAIL' AS severity
 ) checks WHERE actual IS DISTINCT FROM expected AND severity='FAIL';
 IF problems IS NOT NULL THEN RAISE EXCEPTION 'analytics_build failed: %',problems; END IF;
END $$;
