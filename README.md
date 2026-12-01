# SalesOS – setup
1. Supabase → SQL Editor → paste `supabase/schema.sql` → Run (safe to re-run when upgrading).
   Authentication → Email → turn OFF "Confirm email" for easy start.
2. Vercel env variables: `SUPABASE_URL`, `SUPABASE_ANON_KEY` (Supabase → Settings → API). Redeploy after adding.
3. Deploy: unzip → upload to a GitHub repo → import in Vercel (Vercel's dashboard has no raw zip upload).
4. Admin: open the site → "Admin login" → "First time? Create admin account" (email is fixed to jjatan220@gmail.com).
5. Employees: "Create account" with Employee ID (required) and reporting manager.
6. Invoice letterhead: edit `const CO=` near the top of `public/index.html`.
