DO $$ BEGIN
 IF current_database() <> 'retail_insights' THEN RAISE EXCEPTION 'Wrong database'; END IF;
 CREATE SCHEMA IF NOT EXISTS ops;
 CREATE TABLE IF NOT EXISTS ops.runs (
 run_id bigint generated always as identity primary key, started_at timestamptz default clock_timestamp(),
 finished_at timestamptz, status text not null check(status in ('running','failed','published')));
 CREATE UNIQUE INDEX IF NOT EXISTS single_run ON ops.runs(status) WHERE status='running';
 INSERT INTO ops.runs(status) VALUES ('running');
END $$;
