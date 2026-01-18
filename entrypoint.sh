#!/bin/sh
set -e

# Run database deployment script (migrations + seeders)
echo "🚀 Running database deployment..."

# Attempt to run migrations. If they fail, we log it and exit.
# In a real-world scenario, you might want to wait for the DB to be ready.
if npm run db:deploy; then
    echo "✅ Database deployment successful."
else
    echo "❌ Database deployment failed. Check your environment variables and DB connection."
    exit 1
fi

# Start the Next.js application
echo "✨ Starting Ramble Agency application..."
# The standalone output puts the app in the root of the copy
node server.js
