DO $$ BEGIN
 IF current_database() <> 'retail_insights' OR NOT EXISTS (SELECT FROM ops.runs WHERE status='running') THEN RAISE EXCEPTION 'No active run'; END IF;
 DROP SCHEMA IF EXISTS analytics CASCADE;
 DROP SCHEMA IF EXISTS warehouse CASCADE;
 DROP SCHEMA IF EXISTS cleaned CASCADE;
 ALTER SCHEMA cleaned_build RENAME TO cleaned;
 ALTER SCHEMA warehouse_build RENAME TO warehouse;
 ALTER SCHEMA analytics_build RENAME TO analytics;
 UPDATE ops.runs SET status='published',finished_at=clock_timestamp() WHERE status='running';
END $$;
