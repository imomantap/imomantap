"""Integration checks against the configured Lovable Cloud database."""
import json
import subprocess
import unittest


def query(sql):
    result = subprocess.run(
        ["lovable", "supabase", "query", "--json", sql],
        check=True, capture_output=True, text=True,
    )
    return json.loads(result.stdout)["rows"]


class PatientRegistrationTest(unittest.TestCase):
    def test_signup_provisions_patient_records(self):
        rows = query("SELECT pg_get_triggerdef(oid) AS definition, tgenabled FROM pg_trigger WHERE tgrelid='auth.users'::regclass AND tgname='on_auth_user_created' AND NOT tgisinternal")
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]["tgenabled"], "O")
        self.assertIn("AFTER INSERT", rows[0]["definition"])
        self.assertIn("handle_new_user()", rows[0]["definition"])
        function = query("SELECT pg_get_functiondef(oid) AS definition FROM pg_proc WHERE pronamespace='public'::regnamespace AND proname='handle_new_user'")[0]["definition"]
        self.assertIn("INSERT INTO public.profiles", function)
        self.assertIn("INSERT INTO public.user_roles", function)
        self.assertIn("VALUES (NEW.id, 'pasien')", function)

    def test_existing_registration_has_patient_role(self):
        rows = query("SELECT p.is_verified, r.role FROM public.profiles p JOIN public.user_roles r ON r.user_id=p.user_id WHERE p.user_id='4b7ca741-a419-4784-916b-964e0eba0984'")
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0]["role"], "pasien")

    def test_medical_staff_approval_is_saved(self):
        rows = query("SELECT p.is_verified, p.verified_by, r.role FROM public.profiles p JOIN public.user_roles r ON r.user_id=p.verified_by WHERE p.user_id='4b7ca741-a419-4784-916b-964e0eba0984'")
        self.assertEqual(rows, [{"is_verified": True, "verified_by": "967bb4dd-22b8-470f-bf78-5ef4f9c9c865", "role": "apoteker"}])

    def test_approved_phone_account_can_authenticate_without_email_link(self):
        rows = query("SELECT email_confirmed_at IS NOT NULL AS activated FROM auth.users WHERE id='4b7ca741-a419-4784-916b-964e0eba0984'")
        self.assertEqual(rows, [{"activated": True}])


if __name__ == "__main__":
    unittest.main()