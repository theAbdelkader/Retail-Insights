UPDATE ops.runs SET status='failed', finished_at=clock_timestamp() WHERE status='running';
