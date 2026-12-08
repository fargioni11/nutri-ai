# Build from repo root: docker build -f apps/api/Dockerfile .
FROM node:24-bookworm-slim AS build
WORKDIR /repo
RUN npm i -g pnpm@10.28.0
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY apps/api/package.json apps/api/
RUN pnpm install --frozen-lockfile --filter api
COPY apps/api apps/api
RUN pnpm --filter api build && pnpm --filter api deploy --prod --legacy /out \
 && cp -r apps/api/dist apps/api/prisma apps/api/prisma.config.ts /out/

FROM node:24-bookworm-slim
ENV NODE_ENV=production
WORKDIR /app
COPY --from=build /out ./
COPY ai/prompts ./ai/prompts
USER node
EXPOSE 3000
# Run migrations as a separate release step: `npx prisma migrate deploy` (see docs/OPERATIONS.md).
CMD ["node", "dist/src/main.js"]
