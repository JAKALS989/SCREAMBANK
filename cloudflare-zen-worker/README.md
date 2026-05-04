# Cloudflare Worker: Zen Payment Notify Bonus Job

Updated with **scheduled cron job** for periodic bonus notifications.

## Features
- HTTP `/query`: Submit txn, query R2 for job, compute Zen auth, store pending in KV.
- **Cron `* * * * *` (hourly)**: Scans KV pending txns, processes bonus notify, updates status.

## Setup & Deploy
```
cd cloudflare-zen-worker
npm install  # Done
npx wrangler login
# Dashboard: Create KV 'zen-kv', R2 'jobs-bucket', update wrangler.toml IDs
npx wrangler deploy
```

## Example
Submit: `/query?txn=test&amp;amount=100`
Cron logs: Check Worker logs for scheduledTime & processed jobs.
