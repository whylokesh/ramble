#!/bin/sh
set -e

# Run database deployment script (migrations + seeders)
# This uses the script we created earlier which is idempotent
echo "🚀 Running database deployment..."
npm run db:deploy

# Start the Next.js application
echo "✨ Starting Ramble Agency application..."
node server.js
