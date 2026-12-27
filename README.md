# Our Little World ♡

A mobile-first private couples' memory space built with plain HTML/CSS/JS and Supabase.

## Included in this first build
- Email/password sign-up and login
- One private shared space for exactly two accounts (create + invite-code join)
- RLS-protected memories, special days, letters, diary entries, songs, places and notifications
- Private photo/video bucket with signed URLs
- Special-day countdowns and relationship day count-up
- Couple question prompts, this-or-that and Memory Roulette
- Interactive relationship timeline assembled from saved items
- In-app notifications + browser notifications while the app is open and permission is granted

## Setup

1. Create a **new Supabase project just for Our Little World** (don't reuse a project that holds unrelated app data).
2. In Supabase → SQL Editor, run all of `schema.sql`.
3. In Supabase → Project Settings / Connect, copy the **Project URL** and **publishable key**.
4. Open `app.js` and replace:
   - `PASTE_YOUR_SUPABASE_PROJECT_URL`
   - `PASTE_YOUR_SUPABASE_PUBLISHABLE_KEY`
   Use only the publishable key in this browser app. Never paste a service-role/secret key here.
5. Open `index.html` locally or host the folder on GitHub Pages / Netlify / Cloudflare Pages.
6. Create your account using your email. Confirm your email if Supabase asks.
7. Log in and create the shared space. Open More → Show invite code and send it to your partner.
8. Your partner creates their own account, logs in, and joins with that code.

## Important configuration
- In Supabase Auth → URL Configuration, add your deployed website URL to Site URL and Redirect URLs.
- For easiest first test, keep email confirmation enabled and confirm both accounts.
- The invite code is intended for one partner. Do not post it publicly.
- The bucket is private; media is displayed using short-lived signed URLs.
- The browser notification feature is best-effort while the site is open. Reliable push notifications when the site is closed need a service worker + push subscription + server-side sender (next milestone).
- The current build uses the user's local timezone for date display. Special day dates are stored as calendar dates.

## Suggested next upgrades
1. Proper PWA install icon + offline shell
2. Scheduled push notifications for birthdays and anniversaries
3. Letter reveal scheduling enforcement (server-side)
4. Memory reactions/comments and editing/deleting content
5. Partner profile names/photos and couple-specific themes
6. Admin recovery / invite-code rotation

## Security notes
The SQL enables RLS on every public content table. The app has no service-role key. Keep the Supabase project private and do not disable RLS. Review the policies before adding any new tables.
