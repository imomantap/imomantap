-- Enums
DO $$ BEGIN CREATE TYPE public.app_role AS ENUM ('pasien','apoteker','admin'); EXCEPTION WHEN duplicate_object THEN null; END $$;
DO $$ BEGIN CREATE TYPE public.disease_type AS ENUM ('hipertensi','kolesterol','gula_darah'); EXCEPTION WHEN duplicate_object THEN null; END $$;

-- Roles table
CREATE TABLE IF NOT EXISTS public.user_roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role public.app_role NOT NULL,
  UNIQUE (user_id, role)
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.user_roles TO authenticated;
GRANT ALL ON public.user_roles TO service_role;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

CREATE OR REPLACE FUNCTION public.has_role(_user_id uuid, _role public.app_role)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = _user_id AND role = _role)
$$;

CREATE OR REPLACE FUNCTION public.is_staff()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles
    WHERE user_id = auth.uid() AND role IN ('apoteker','admin')
  )
$$;

CREATE OR REPLACE FUNCTION public.current_user_role()
RETURNS public.app_role LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT role FROM public.user_roles WHERE user_id = auth.uid()
  ORDER BY CASE role WHEN 'admin' THEN 1 WHEN 'apoteker' THEN 2 ELSE 3 END
  LIMIT 1
$$;

DROP POLICY IF EXISTS "Users read own roles" ON public.user_roles;
CREATE POLICY "Users read own roles" ON public.user_roles FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.is_staff());
DROP POLICY IF EXISTS "Admins manage roles" ON public.user_roles;
CREATE POLICY "Admins manage roles" ON public.user_roles FOR ALL TO authenticated
  USING (public.has_role(auth.uid(),'admin')) WITH CHECK (public.has_role(auth.uid(),'admin'));

-- Profiles
CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL UNIQUE,
  full_name text,
  age integer,
  gender text,
  address text,
  phone_number text,
  emergency_contact text,
  height numeric,
  weight numeric,
  is_verified boolean DEFAULT false,
  verified_by uuid,
  target_sistolik numeric,
  target_diastolik numeric,
  target_gula_puasa numeric,
  target_gula_pp numeric,
  target_kolesterol numeric,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.profiles TO authenticated;
GRANT ALL ON public.profiles TO service_role;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Own or staff read profiles" ON public.profiles;
CREATE POLICY "Own or staff read profiles" ON public.profiles FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR public.is_staff());
DROP POLICY IF EXISTS "Insert own profile" ON public.profiles;
CREATE POLICY "Insert own profile" ON public.profiles FOR INSERT TO authenticated
  WITH CHECK (user_id = auth.uid() OR public.is_staff());
DROP POLICY IF EXISTS "Update own or staff profile" ON public.profiles;
CREATE POLICY "Update own or staff profile" ON public.profiles FOR UPDATE TO authenticated
  USING (user_id = auth.uid() OR public.is_staff()) WITH CHECK (user_id = auth.uid() OR public.is_staff());
DROP POLICY IF EXISTS "Admins delete profiles" ON public.profiles;
CREATE POLICY "Admins delete profiles" ON public.profiles FOR DELETE TO authenticated
  USING (public.has_role(auth.uid(),'admin'));

-- Medications
CREATE TABLE IF NOT EXISTS public.medications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  name text NOT NULL,
  disease_type public.disease_type NOT NULL,
  dosage text,
  unit text,
  quantity numeric,
  instructions text,
  schedule_time text[] NOT NULL DEFAULT '{}',
  refill_reminder integer,
  is_active boolean DEFAULT true,
  is_approved boolean DEFAULT false,
  approved_by uuid,
  prescribed_by uuid,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.medications TO authenticated;
GRANT ALL ON public.medications TO service_role;
ALTER TABLE public.medications ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Own or staff medications" ON public.medications;
CREATE POLICY "Own or staff medications" ON public.medications FOR ALL TO authenticated
  USING (user_id = auth.uid() OR public.is_staff()) WITH CHECK (user_id = auth.uid() OR public.is_staff());

-- Adherence logs
CREATE TABLE IF NOT EXISTS public.adherence_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  medication_id uuid NOT NULL REFERENCES public.medications(id) ON DELETE CASCADE,
  scheduled_date date,
  scheduled_time text,
  taken_at timestamptz,
  is_taken boolean DEFAULT false,
  is_late boolean DEFAULT false,
  status text,
  notes text,
  reported_by uuid,
  created_at timestamptz DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.adherence_logs TO authenticated;
GRANT ALL ON public.adherence_logs TO service_role;
ALTER TABLE public.adherence_logs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Own or staff adherence" ON public.adherence_logs;
CREATE POLICY "Own or staff adherence" ON public.adherence_logs FOR ALL TO authenticated
  USING (user_id = auth.uid() OR public.is_staff()) WITH CHECK (user_id = auth.uid() OR public.is_staff());

-- Measurements
CREATE TABLE IF NOT EXISTS public.measurements (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  disease_type public.disease_type NOT NULL,
  sistolik numeric,
  diastolik numeric,
  gula_puasa numeric,
  gula_pp numeric,
  kolesterol numeric,
  meal_description text,
  measurement_time timestamptz DEFAULT now(),
  stress_level integer,
  water_intake numeric,
  is_abnormal boolean DEFAULT false,
  notes text,
  reviewed_by uuid,
  created_at timestamptz DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.measurements TO authenticated;
GRANT ALL ON public.measurements TO service_role;
ALTER TABLE public.measurements ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Own or staff measurements" ON public.measurements;
CREATE POLICY "Own or staff measurements" ON public.measurements FOR ALL TO authenticated
  USING (user_id = auth.uid() OR public.is_staff()) WITH CHECK (user_id = auth.uid() OR public.is_staff());