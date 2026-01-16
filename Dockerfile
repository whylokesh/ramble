FROM node:18-alpine AS base

# Install dependencies only when needed
FROM base AS deps
# Check https://github.com/nodejs/docker-node/tree/b4117f9333da4138b03a546ec926ef50a31506c3#nodealpine to understand why libc6-compat might be needed.
RUN apk add --no-cache libc6-compat
WORKDIR /app

# Install dependencies based on the preferred package manager
COPY package.json package-lock.json* ./
RUN npm ci

# Rebuild the source code only when needed
FROM base AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .

# Next.js collects completely anonymous telemetry data about general usage.
# Learn more here: https://nextjs.org/telemetry
# Uncomment the following line in case you want to disable telemetry during the build.
ENV NEXT_TELEMETRY_DISABLED 1

RUN npm run build

# Stage to install only production dependencies
# We need this because standalone output prunes dependencies that aren't imported in server.js,
# but we need sequelize-cli and others for our custom entrypoint script.
FROM base AS prod-deps
WORKDIR /app
COPY package.json package-lock.json* ./
RUN npm ci --omit=dev

# Production image, copy all the files and run next
FROM base AS runner
WORKDIR /app

ENV NODE_ENV production
# Uncomment the following line in case you want to disable telemetry during runtime.
# ENV NEXT_TELEMETRY_DISABLED 1

RUN addgroup --system --gid 1001 nodejs
RUN adduser --system --uid 1001 nextjs

# Copy the full production node_modules to ensure sequelize-cli and others are available
COPY --from=prod-deps /app/node_modules ./node_modules

COPY --from=builder /app/public ./public
COPY --from=builder /app/database ./database
COPY --from=builder /app/scripts ./scripts
COPY --from=builder /app/.sequelizerc ./.sequelizerc
COPY --from=builder /app/package.json ./package.json

# Automatically leverage output traces to reduce image size
# https://nextjs.org/docs/advanced-features/output-file-tracing
# Note: standalone overwrites parts of node_modules, which is fine as long as we have the base set.
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static
COPY --from=builder --chown=nextjs:nodejs /app/entrypoint.sh ./entrypoint.sh

# Install only production dependencies needed for the migration script
# Note: standalone build includes necessary app deps, but we might need 
# sequelize-cli or other devDeps for the deploy-db script if they aren't bundled.
# Ideally deploy-db.js would depend only on runtime deps, but it uses sequelize-cli.
# For simplicity in this specific "deploy in start" request, we need these tools available.
# However, usually standalone output doesn't include devDependencies.
# We will copy node_modules from builder to be safe for the migration script execution 
# since it relies on sequelize-cli which is likely a devDep.
# A better approach is usually to use the standalone node_modules for the app, 
# and maybe install just what's needed for migration. 
# BUT, copying the full node_modules might negate safe-guarding size.
# Let's try to just copy the necessary parts or rely on standalone.
# Standalone DOES NOT include devDependencies.
# Since `sequelize-cli` is in `dependencies` in the package.json we saw? 
# Let's check package.json... No, likely in devDeps.
# Wait, let's check package.json from previous steps.

# Checking package.json...
# "sequelize": "^6.37.3", // dependency
# "sequelize-cli": "^6.6.2", // dependency (lines 26-27 in Step 126 output) 
# Ah! sequelize-cli IS in "dependencies", not "devDependencies". 
# This means it WILL be installed in `deps` stage and normally available.
# However, nextjs standalone output only creates a minimal node_modules for the APP only.
# It might prune things not imported in the nextjs app code. 
# To be safe for the "npm run db:deploy" script, we should probably just install essentials 
# or rely on the fact that if it's in "dependencies", it might be there.
# Let's try to trust the standalone build first, but if `sequelize-cli` is stripped 
# because it's not imported in the actual user-facing app, it will fail.
# Strategy: We will copy the `node_modules` from the `deps` stage or `builder` to ensure 
# `sequelize-cli` is available for the entrypoint script.
# Actually config.js is needed too.

# Correct approach:
# The standalone server.js keeps its own dependencies in .next/standalone/node_modules.
# But our `scripts/deploy-db.js` needs `sequelize-cli`.
# Let's verify if `sequelize-cli` is reachable.
# To be absolutely sure, we can just install production dependencies again in the runner 
# or copy specific folders. 
# For now, let's assume we might need to reinstall or copy.
# Given the user wants a simple "deploy" flow, let's copy the `node_modules` from prod install.

USER nextjs

EXPOSE 3000

ENV PORT 3000
# set hostname to localhost
ENV HOSTNAME "0.0.0.0"

# Make entrypoint executable (chmod is sometimes tricky in multi-stage, 
# better to do it before switching user or in builder)
USER root
RUN chmod +x ./entrypoint.sh
USER nextjs

ENTRYPOINT ["./entrypoint.sh"]
