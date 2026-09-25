-- Appointments
CREATE TABLE IF NOT EXISTS public.appointments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  appointment_date date NOT NULL,
  appointment_time text,
  doctor_name text,
  hospital_name text,
  notes text,
  reminder_days integer[],
  is_confirmed boolean DEFAULT false,
  confirmed_by uuid,
  is_attended boolean DEFAULT false,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.appointments TO authenticated;
GRANT ALL ON public.appointments TO service_role;
ALTER TABLE public.appointments ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Own or staff appointments" ON public.appointments;
CREATE POLICY "Own or staff appointments" ON public.appointments FOR ALL TO authenticated
  USING (user_id = auth.uid() OR public.is_staff()) WITH CHECK (user_id = auth.uid() OR public.is_staff());

-- Consultations
CREATE TABLE IF NOT EXISTS public.consultation_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  patient_id uuid NOT NULL,
  pharmacist_id uuid,
  title text,
  description text,
  priority text DEFAULT 'normal',
  status text DEFAULT 'pending',
  response text,
  responded_at timestamptz,
  responded_by uuid,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.consultation_requests TO authenticated;
GRANT ALL ON public.consultation_requests TO service_role;
ALTER TABLE public.consultation_requests ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Own or staff consultations" ON public.consultation_requests;
CREATE POLICY "Own or staff consultations" ON public.consultation_requests FOR ALL TO authenticated
  USING (patient_id = auth.uid() OR public.is_staff()) WITH CHECK (patient_id = auth.uid() OR public.is_staff());

CREATE TABLE IF NOT EXISTS public.consultation_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  consultation_id uuid NOT NULL REFERENCES public.consultation_requests(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL,
  message text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.consultation_messages TO authenticated;
GRANT ALL ON public.consultation_messages TO service_role;
ALTER TABLE public.consultation_messages ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Participants read messages" ON public.consultation_messages;
CREATE POLICY "Participants read messages" ON public.consultation_messages FOR SELECT TO authenticated
  USING (public.is_staff() OR EXISTS (
    SELECT 1 FROM public.consultation_requests c
    WHERE c.id = consultation_id AND c.patient_id = auth.uid()));
DROP POLICY IF EXISTS "Participants send messages" ON public.consultation_messages;
CREATE POLICY "Participants send messages" ON public.consultation_messages FOR INSERT TO authenticated
  WITH CHECK (sender_id = auth.uid() AND (public.is_staff() OR EXISTS (
    SELECT 1 FROM public.consultation_requests c
    WHERE c.id = consultation_id AND c.patient_id = auth.uid())));

-- Educational content
CREATE TABLE IF NOT EXISTS public.educational_content (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  content text NOT NULL,
  author text,
  disease_type text,
  tags text[],
  read_time integer,
  view_count integer DEFAULT 0,
  is_published boolean DEFAULT true,
  published_by uuid,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.educational_content TO authenticated;
GRANT ALL ON public.educational_content TO service_role;
ALTER TABLE public.educational_content ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Read published content" ON public.educational_content;
CREATE POLICY "Read published content" ON public.educational_content FOR SELECT TO authenticated
  USING (is_published OR public.is_staff());
DROP POLICY IF EXISTS "Staff manage content" ON public.educational_content;
CREATE POLICY "Staff manage content" ON public.educational_content FOR ALL TO authenticated
  USING (public.is_staff()) WITH CHECK (public.is_staff());

-- Medication catalog
CREATE TABLE IF NOT EXISTS public.medication_catalog (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  disease_type public.disease_type NOT NULL,
  dosage text,
  notes text,
  is_active boolean NOT NULL DEFAULT true,
  created_by uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.medication_catalog TO authenticated;
GRANT ALL ON public.medication_catalog TO service_role;
ALTER TABLE public.medication_catalog ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Read catalog" ON public.medication_catalog;
CREATE POLICY "Read catalog" ON public.medication_catalog FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "Staff manage catalog" ON public.medication_catalog;
CREATE POLICY "Staff manage catalog" ON public.medication_catalog FOR ALL TO authenticated
  USING (public.is_staff()) WITH CHECK (public.is_staff());

-- Health screenings
CREATE TABLE IF NOT EXISTS public.health_screenings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid,
  respondent_code text NOT NULL,
  full_name text NOT NULL,
  gender text NOT NULL,
  age integer,
  sistolik numeric,
  diastolik numeric,
  gula_darah numeric,
  kolesterol numeric,
  asam_urat numeric,
  notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.health_screenings TO authenticated;
GRANT ALL ON public.health_screenings TO service_role;
ALTER TABLE public.health_screenings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Own or staff screenings" ON public.health_screenings;
CREATE POLICY "Own or staff screenings" ON public.health_screenings FOR ALL TO authenticated
  USING (user_id = auth.uid() OR public.is_staff()) WITH CHECK (user_id = auth.uid() OR public.is_staff());

-- Notification logs
CREATE TABLE IF NOT EXISTS public.notification_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  title text,
  message text,
  type text,
  link text,
  sent_via text[],
  is_read boolean DEFAULT false,
  sent_at timestamptz DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.notification_logs TO authenticated;
GRANT ALL ON public.notification_logs TO service_role;
ALTER TABLE public.notification_logs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Own or staff notifications" ON public.notification_logs;
CREATE POLICY "Own or staff notifications" ON public.notification_logs FOR ALL TO authenticated
  USING (user_id = auth.uid() OR public.is_staff()) WITH CHECK (user_id = auth.uid() OR public.is_staff());

-- Patient logbook
CREATE TABLE IF NOT EXISTS public.patient_logbook (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  entry_date date NOT NULL DEFAULT current_date,
  title text NOT NULL,
  content text,
  recommendation text,
  status text NOT NULL DEFAULT 'draft',
  created_by uuid,
  updated_by uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.patient_logbook TO authenticated;
GRANT ALL ON public.patient_logbook TO service_role;
ALTER TABLE public.patient_logbook ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Own or staff logbook" ON public.patient_logbook;
CREATE POLICY "Own or staff logbook" ON public.patient_logbook FOR ALL TO authenticated
  USING (user_id = auth.uid() OR public.is_staff()) WITH CHECK (user_id = auth.uid() OR public.is_staff());

-- Push subscriptions
CREATE TABLE IF NOT EXISTS public.push_subscriptions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  endpoint text NOT NULL UNIQUE,
  p256dh text NOT NULL,
  auth_key text NOT NULL,
  user_agent text,
  last_used_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.push_subscriptions TO authenticated;
GRANT ALL ON public.push_subscriptions TO service_role;
ALTER TABLE public.push_subscriptions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Own push subscriptions" ON public.push_subscriptions;
CREATE POLICY "Own push subscriptions" ON public.push_subscriptions FOR ALL TO authenticated
  USING (user_id = auth.uid() OR public.is_staff()) WITH CHECK (user_id = auth.uid() OR public.is_staff());

-- Audit logs
CREATE TABLE IF NOT EXISTS public.system_audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid,
  action text,
  table_name text,
  record_id text,
  old_data jsonb,
  new_data jsonb,
  ip_address text,
  created_at timestamptz DEFAULT now()
);
GRANT SELECT, INSERT ON public.system_audit_logs TO authenticated;
GRANT ALL ON public.system_audit_logs TO service_role;
ALTER TABLE public.system_audit_logs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Staff read audit" ON public.system_audit_logs;
CREATE POLICY "Staff read audit" ON public.system_audit_logs FOR SELECT TO authenticated USING (public.is_staff());
DROP POLICY IF EXISTS "Authenticated write audit" ON public.system_audit_logs;
CREATE POLICY "Authenticated write audit" ON public.system_audit_logs FOR INSERT TO authenticated WITH CHECK (true);

-- App settings
CREATE TABLE IF NOT EXISTS public.app_settings (
  key text PRIMARY KEY,
  value jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_at timestamptz NOT NULL DEFAULT now(),
  updated_by uuid
);
GRANT SELECT ON public.app_settings TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.app_settings TO authenticated;
GRANT ALL ON public.app_settings TO service_role;
ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Admins manage app settings" ON public.app_settings;
CREATE POLICY "Admins manage app settings" ON public.app_settings FOR ALL TO authenticated
  USING (public.has_role(auth.uid(),'admin')) WITH CHECK (public.has_role(auth.uid(),'admin'));
DROP POLICY IF EXISTS "Anyone reads branding" ON public.app_settings;
CREATE POLICY "Anyone reads branding" ON public.app_settings FOR SELECT TO anon, authenticated USING (key = 'branding');
INSERT INTO public.app_settings (key, value) VALUES ('auto_backup', '{"mode":"off"}'::jsonb) ON CONFLICT (key) DO NOTHING;

-- Cron token
CREATE SCHEMA IF NOT EXISTS private;
CREATE TABLE IF NOT EXISTS private.cron_token (id int PRIMARY KEY DEFAULT 1, token text NOT NULL);
INSERT INTO private.cron_token(token) VALUES (encode(extensions.gen_random_bytes(32),'hex')) ON CONFLICT DO NOTHING;
REVOKE ALL ON SCHEMA private FROM anon, authenticated;
CREATE OR REPLACE FUNCTION public.verify_cron_token(_token text) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = private AS $$
  SELECT EXISTS(SELECT 1 FROM private.cron_token WHERE token = _token)
$$;
REVOKE EXECUTE ON FUNCTION public.verify_cron_token(text) FROM public, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.verify_cron_token(text) TO service_role;