# Our Little World ♡

Private, mobile-first couples' memory space built with HTML, CSS, JavaScript and Supabase.

## Backend
- Supabase project: our-little-world
- Region: ap-southeast-1 (Singapore)
- Project ref: rebtyvtkavjazxubydfi
- Database schema and private media bucket have been created.

## Add the website files
Upload the contents of the `our-little-world/` folder from the configured starter ZIP into the root of this repository:
- index.html
- styles.css
- app.js
- schema.sql

The configured ZIP has the Supabase project URL and publishable key already placed in `app.js`. The publishable key is intended for browser use; never add a service-role or secret key to frontend code.

## Auth configuration
In Supabase → Authentication → URL Configuration, set the Site URL and add the deployed website URL to Redirect URLs.

## Privacy
The database uses row-level security to restrict shared content to the two members of a couple space. The media bucket is private. Keep the invite code private and share it only with your partner.
