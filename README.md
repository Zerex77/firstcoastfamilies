# First Coast Families

Family events, all-ages concerts and kid-friendly places across Northeast Florida.
Live at https://firstcoastfamilies.com (GitHub Pages + Supabase).

## What's here

| Path | What it is |
| --- | --- |
| `index.html` | The public site: This weekend picks, month calendar, Events, Places and Saved tabs, search, Near me, newsletter signup, "List your event" form, ad inquiry form |
| `admin.html` | Private admin page: review queue, import sweep finds, feature/unpublish listings, copy newsletter emails |
| `css/site.css` | Shared styles (pastel-blue design, light and dark) |
| `js/config.js` | Your Supabase URL and anon key |
| `js/data.js` | Database client and row mapping shared by both pages |
| `lights.html` + `js/lights.js` | Christmas Lights Map: glowing map pins, "Lit" votes, driving-tour builder, add-a-display and owner-removal forms |
| `supabase/upgrade-2026-12.sql` | Photo columns and the `user_saves` table for signed-in saves (run before merging the Dec 2026 UX update) |
| `supabase/lights.sql` | Tables for light displays and votes, plus the 18 seeded 2026 displays |
| `data/trucks.json` | Food truck data (paused: the Trucks tab is off; restore `js/trucks.js` from git history to bring it back) |
| `data/sweep.json` | New events found by the twice-a-month scheduled task; imported from the admin page |
| `supabase/schema.sql` | Tables, security rules and nightly cleanup |
| `supabase/trucks.sql` | Table for stops posted by truck owners, plus nightly cleanup |
| `supabase/seed.sql` | The 77 listings moved over from the preview |
| `og.png`, `og-lights.png`, `apple-touch-icon.png` | Link preview images for Facebook/iMessage and the home-screen icon |
| `CNAME` | Tells GitHub Pages to serve firstcoastfamilies.com |

## One-time setup

1. **Supabase project.** In Supabase, create a new project named `firstcoastfamilies`.
2. **Database.** SQL Editor → New query → paste `supabase/schema.sql` → Run. Then do the same with `supabase/seed.sql`.
   If the cleanup block at the end of the schema errors, enable `pg_cron` under Database → Extensions and run that block again.
3. **Keys.** Project Settings → API. Copy the Project URL and the `anon` `public` key into `js/config.js`. (Never put the `service_role` key in this repo.)
4. **Sign-in links.** Authentication → URL Configuration: set Site URL to `https://firstcoastfamilies.com` and add `https://firstcoastfamilies.com/admin.html` to Redirect URLs.
5. **Make yourself admin.** Open `/admin.html`, sign in with your email link, and run the one line of SQL it shows you.
6. **GitHub Pages.** Repo Settings → Pages → Deploy from branch `main`, folder `/`. Custom domain: `firstcoastfamilies.com`, then tick Enforce HTTPS once it's offered.
7. **GoDaddy DNS.** Same as playsproutle.com:
   - Four `A` records for `@`: `185.199.108.153`, `185.199.109.153`, `185.199.110.153`, `185.199.111.153`
   - One `CNAME` record: `www` → `zerex77.github.io`
   - Remove GoDaddy's default parked `A` record for `@` if there is one.

## How new events arrive

- On the 1st and 15th, a scheduled task finds upcoming family events and writes them to `data/sweep.json` in this repo.
- On `/admin.html`, tap **Import new finds**, then Approve or Reject each one.
- Venue submissions from the public form land in the same queue.
- Past events are removed automatically every morning by the database itself.

## Food trucks

Paused for now. The tab, map and form are removed from the site. `data/trucks.json`, `supabase/trucks.sql` and the admin approval code are left in place, and `js/trucks.js` is in git history.

## Christmas Lights Map

1. Supabase → SQL Editor → paste `supabase/lights.sql` → Run.
2. Open `/admin.html` → **Christmas lights** → tap **Pin missing locations** (takes about 20 seconds; it looks up each address on OpenStreetMap).
3. Share `firstcoastfamilies.com/lights.html` in local Facebook groups and Nextdoor.

- New displays from the public form land in the review queue; approving one pins it on the map.
- "Is this your home?" requests also land in the queue. Approving a removal deletes the display.
- **Make featured** on the admin page gives a display a gold ring and puts it at the top of the list: that's the spot to sell to light installers and sponsors.
- Displays disappear a week after their last night. The homepage banner shows Nov 10 to Jan 18.

## Photos, locations and sign-in (Dec 2026)

- **Photos:** admin → Live listings (or Christmas lights) → **Add photo**, paste an https link to the venue's own photo or one you took. Cards without a photo show category art.
- **Locations:** admin → **Needs a location** lists upcoming listings with no real address. Type it and tap Save; approving a submission also looks up its address now.
- **Sign-in:** the Saved tab offers an emailed sign-in link so saves sync across devices. Supabase's built-in email only reaches your own team's addresses, so set up custom SMTP (Authentication → Emails → SMTP settings; Resend's free plan works) before families can sign in.
