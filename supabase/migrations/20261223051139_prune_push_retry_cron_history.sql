DO $schedule$
DECLARE
  v_job_id bigint;
BEGIN
  SELECT jobid
    INTO v_job_id
  FROM cron.job
  WHERE jobname = 'muday-cron-run-history-cleanup'
    AND database = current_database();

  IF v_job_id IS NOT NULL THEN
    PERFORM cron.unschedule(v_job_id);
  END IF;

  PERFORM cron.schedule(
    'muday-cron-run-history-cleanup',
    '15 3 * * *',
    $command$
      DELETE FROM cron.job_run_details
      WHERE jobid IN (
        SELECT jobid
        FROM cron.job
        WHERE jobname IN (
          'muday-push-delivery-retry',
          'muday-cron-run-history-cleanup'
        )
      )
      AND end_time < now() - interval '7 days';
    $command$
  );
END;
$schedule$;
