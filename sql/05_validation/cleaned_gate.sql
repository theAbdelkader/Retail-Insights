DO $$ DECLARE problems text; BEGIN
 SELECT string_agg(test, ', ') INTO problems FROM (
SELECT 'cleaned_build' AS layer, 'customers accepted' AS test, (SELECT count(*) FROM cleaned_build.customers)::numeric AS actual, 9::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'customers exceptions' AS test, (SELECT count(*) FROM cleaned_build.exceptions WHERE source_name='customers')::numeric AS actual, 2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'sellers accepted' AS test, (SELECT count(*) FROM cleaned_build.sellers)::numeric AS actual, 6::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'sellers exceptions' AS test, (SELECT count(*) FROM cleaned_build.exceptions WHERE source_name='sellers')::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'products accepted' AS test, (SELECT count(*) FROM cleaned_build.products)::numeric AS actual, 9::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'products exceptions' AS test, (SELECT count(*) FROM cleaned_build.exceptions WHERE source_name='products')::numeric AS actual, 1::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'orders accepted' AS test, (SELECT count(*) FROM cleaned_build.orders)::numeric AS actual, 8::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'orders exceptions' AS test, (SELECT count(*) FROM cleaned_build.exceptions WHERE source_name='orders')::numeric AS actual, 2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'order_items accepted' AS test, (SELECT count(*) FROM cleaned_build.order_items)::numeric AS actual, 8::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'order_items exceptions' AS test, (SELECT count(*) FROM cleaned_build.exceptions WHERE source_name='order_items')::numeric AS actual, 2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'order_reviews accepted' AS test, (SELECT count(*) FROM cleaned_build.order_reviews)::numeric AS actual, 3::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'order_reviews exceptions' AS test, (SELECT count(*) FROM cleaned_build.exceptions WHERE source_name='order_reviews')::numeric AS actual, 3::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'order_payments accepted' AS test, (SELECT count(*) FROM cleaned_build.order_payments)::numeric AS actual, 8::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'order_payments exceptions' AS test, (SELECT count(*) FROM cleaned_build.exceptions WHERE source_name='order_payments')::numeric AS actual, 1::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'State format' AS test, (SELECT count(*) FROM cleaned_build.customers WHERE state !~ '^[A-Z]{2}$' OR state IS NULL)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'City normalization' AS test, (SELECT count(*) FROM cleaned_build.customers WHERE city='Sao Paulo' AND zip_code_prefix='01054')::numeric AS actual, 2::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'Unit conversion' AS test, (SELECT weight_g FROM cleaned_build.products WHERE product_id='p_103')::numeric AS actual, 400::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'Decimal comma' AS test, (SELECT price_brl FROM cleaned_build.products WHERE product_id='p_106')::numeric AS actual, 99.9::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'Freight repair' AS test, (SELECT freight_value FROM cleaned_build.order_items WHERE order_id='ord_1002')::numeric AS actual, 25::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'Chronology' AS test, (SELECT count(*) FROM cleaned_build.orders WHERE order_approved_at<order_purchase_timestamp OR order_delivered_customer_date<order_approved_at)::numeric AS actual, 0::numeric AS expected, 'FAIL' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'Unknown installments' AS test, (SELECT count(*) FROM cleaned_build.order_payments WHERE payment_installments IS NULL)::numeric AS actual, 0::numeric AS expected, 'WARN' AS severity
UNION ALL
SELECT 'cleaned_build' AS layer, 'Rejected records' AS test, (SELECT count(*) FROM cleaned_build.exceptions)::numeric AS actual, 0::numeric AS expected, 'WARN' AS severity
 ) checks WHERE actual IS DISTINCT FROM expected AND severity='FAIL';
 IF problems IS NOT NULL THEN RAISE EXCEPTION 'cleaned_build failed: %',problems; END IF;
END $$;
