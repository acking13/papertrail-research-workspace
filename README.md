# Papertrail — Research Workspace

A collaborative workspace for four researchers improving one scientific manuscript. React, TypeScript, Vite and Supabase provide authenticated shared submissions, discussion, real-time refresh, contribution tracking and exports.

## Requirements

- Node.js 20.19+ or 22.12+
- A Supabase project
- A Vercel account for hosting (optional for local development)

## Local setup

1. Install dependencies: `npm install`
2. Copy `.env.example` to `.env.local`.
3. In Supabase, open **Project Settings → API Keys** and copy the project URL and **publishable** key (`sb_publishable_...`) into `.env.local`. A legacy anon/public key also works. Never put a secret or `service_role` key in a `VITE_` variable or browser code.
4. In the Supabase SQL Editor, run `supabase/migrations/20261128000000_initial_schema.sql`.
5. In **Authentication → URL Configuration**, set the local site URL to `http://localhost:5173` and add it to the redirect URL allowlist.
6. To run locally: `npm run dev`. To validate/build: `npm run build`.

Without `.env.local`, the app shows the connection setup instructions instead of pretending that local browser data is shared.

## Securely invite the four researchers

1. In Supabase **Authentication → Providers → Email**, configure email/password. If you need a trusted project owner to bootstrap an account, do that first; then turn off public sign-ups before the workspace is used by the team.
2. In **Authentication → Users**, choose **Invite user** and invite each researcher's email. They follow Supabase's invitation link to establish their password, then sign in to Papertrail. The signup form is for initial setup only; disabling public sign-ups prevents new, uninvited accounts.
3. Each invite creates a researcher profile automatically. To give profiles friendly display names, a project administrator can update `public.researchers.display_name` in the SQL Editor for the corresponding auth user IDs.
4. The first invited user (or a trusted project owner) can be promoted to workspace administrator using the SQL Editor:

   ```sql
   update public.researchers
   set role = 'admin'
   where id = (select id from auth.users where email = 'owner@university.edu');
   ```

   Administrators can maintain the manuscript reference list and merge duplicate findings. Researcher roles cannot promote themselves or edit another researcher's findings. Use a different trusted account as administrator if you want all four contributors to retain researcher permissions.

## Add the manuscript's current references

Import a CSV in Supabase **Table Editor → manuscript_references → Import data from CSV** (or insert rows in the SQL Editor). The table has `title` (required), `authors`, `year`, `journal`, and `doi` columns; omit `id` and `created_at` so PostgreSQL fills them. Use a DOI without a URL or `doi:` prefix where possible. DOI uniqueness is enforced after normalizing DOI URLs and prefixes. For example:

```csv
title,authors,year,journal,doi
"An existing paper title","A. Author; B. Author",2024,"Journal of Examples","10.1234/example.2024.01"
```

The authenticated workspace reads this table to warn when a proposed reference DOI is already cited in the manuscript. Only a workspace admin can change this list through authenticated database access; imports made by a project owner in Supabase's dashboard use the dashboard's privileged database session.

## How to use

- **Overview:** team totals, project completion, category totals, 19-item contribution progress per researcher, recent changes and DOI duplicate warnings.
- **Add finding:** choose one of five categories. Save a draft with a title and partial details; fill it in over time. Existing similar findings and matching DOIs are surfaced while entering details.
- **All findings:** search across titles and details; filter by category, researcher, status, severity, manuscript section (shown in results), publication year and reference verification.
- **Claim / status:** claim an unclaimed item to mark it In Progress and show who is working on it. Authors can edit their own findings and statuses; anyone can read and comment.
- **Discussion:** open a finding to read/add threaded comments, review its current fields and timestamps, and see the contributor and claimant.
- **Export:** download filtered-independent workspace records as CSV or JSON, or a consolidated plain-text report from the Overview.
- **Merge duplicates:** admins can associate a duplicate with another finding. The original finding and discussion are retained in the database with a `merged_into` link; merged records can be inspected with SQL.

The targets are 2 novelty proposals, 2 literature improvements, 5 major problems, 5 improvement opportunities and 5 new references per researcher (19 each, 76 total). Targets are progress indicators, not submission limits. Drafts are not required to be complete before saving.

## Database and security

The migration creates the researcher profiles, five-category findings, comments, edit history and manuscript reference list. RLS restricts data to authenticated users, limits finding edits to their author/admin, restricts profile edits to the profile owner, and gates merges/reference-list management to admins. Claiming is handled by an atomic database function so a second researcher cannot silently take an active claim. Finding, comment and reference changes are published through Supabase Realtime.

Only the Supabase URL and publishable/anon key are used by the browser. These keys are intended for public clients; RLS is the security boundary. Do not put database passwords, access tokens or the service-role key in the repository, hosting environment variables, or browser bundle. Apply schema migrations only from a trusted Supabase SQL Editor or CLI session.

## Deploy to Netlify

1. Import `acking13/papertrail-research-workspace` from GitHub. Netlify detects Vite; use build command `npm run build`, publish directory `dist`, and production branch `master`.
2. Set `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` as production environment variables. The second value is the Supabase publishable key or legacy anon/public key, never a secret key.
3. In Supabase **Authentication → URL Configuration**, set the Site URL to the production Netlify origin and add it to the redirect allowlist. Keep `http://localhost:5173/**` there for local development.

## Deploy to Vercel

1. Push this repository to a GitHub repository that you control.
2. Import it in Vercel; use the Vite defaults (`npm run build`, output directory `dist`).
3. In Vercel **Project → Settings → Environment Variables**, set `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` for Production (and Preview if desired). These are the project's URL and publishable/anon key, never the service-role key.
4. Redeploy after adding variables. Add your production domain to Supabase **Authentication → URL Configuration** site URL and redirect allowlist.
5. Test sign-in from two invited accounts and confirm a new finding appears in both sessions.

## Current limitations

- There is no email notification provider configured; new contributions and comments appear in the live workspace/activity feed.
- Reference verification is a researcher-controlled status. The app does not claim that a DOI or publication has been independently verified.
- The default reference suggestions and manuscript's existing citations must be supplied by your team; no references or credentials are fabricated or bundled.
