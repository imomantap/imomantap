CREATE OR REPLACE FUNCTION public.get_adherence_summary(_user_id uuid, _days integer)
RETURNS TABLE(total bigint, taken bigint, on_time bigint, late bigint, missed bigint, pct numeric)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  WITH l AS (
    SELECT * FROM public.adherence_logs
    WHERE user_id = _user_id
      AND scheduled_date >= (current_date - (_days - 1))
      AND (
        auth.uid() = _user_id
        OR public.is_staff()
      )
  )
  SELECT
    count(*)::bigint AS total,
    count(*) FILTER (WHERE is_taken)::bigint AS taken,
    count(*) FILTER (WHERE is_taken AND NOT coalesce(is_late,false))::bigint AS on_time,
    count(*) FILTER (WHERE is_taken AND coalesce(is_late,false))::bigint AS late,
    count(*) FILTER (WHERE NOT coalesce(is_taken,false))::bigint AS missed,
    CASE WHEN count(*) = 0 THEN 0
         ELSE round((count(*) FILTER (WHERE is_taken))::numeric * 100 / count(*), 1)
    END AS pct
  FROM l;
$$;

CREATE OR REPLACE FUNCTION public.get_adherence_daily(_user_id uuid, _days integer)
RETURNS TABLE(day date, total bigint, taken bigint, pct numeric)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  WITH days AS (
    SELECT generate_series(current_date - (_days - 1), current_date, interval '1 day')::date AS day
  ), l AS (
    SELECT * FROM public.adherence_logs
    WHERE user_id = _user_id
      AND scheduled_date >= (current_date - (_days - 1))
      AND (auth.uid() = _user_id OR public.is_staff())
  )
  SELECT d.day,
         count(l.id)::bigint AS total,
         count(l.id) FILTER (WHERE l.is_taken)::bigint AS taken,
         CASE WHEN count(l.id) = 0 THEN 0
              ELSE round((count(l.id) FILTER (WHERE l.is_taken))::numeric * 100 / count(l.id), 1)
         END AS pct
  FROM days d LEFT JOIN l ON l.scheduled_date = d.day
  GROUP BY d.day
  ORDER BY d.day;
$$;

GRANT EXECUTE ON FUNCTION public.get_adherence_summary(uuid, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_adherence_daily(uuid, integer) TO authenticated;