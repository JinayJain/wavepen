FROM node:20-slim AS base
ENV PNPM_HOME=/pnpm
ENV PATH=/pnpm/bin:$PATH
RUN corepack enable

WORKDIR /app

FROM base AS build
COPY package.json pnpm-lock.yaml ./
RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm install --frozen-lockfile
COPY . .
RUN pnpm build

FROM base AS prod-deps
COPY package.json pnpm-lock.yaml ./
RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm install --prod --frozen-lockfile --ignore-scripts

FROM base
COPY --from=prod-deps /app/node_modules ./node_modules
# Next writes its image/ISR cache under .next; everything else stays root-owned.
COPY --from=build --chown=1000:1000 /app/.next ./.next
COPY --from=build /app/public ./public
COPY package.json next.config.js ./

ENV PORT=5000
EXPOSE 5000
# Numeric so Kubernetes runAsNonRoot can verify it (the image's "node" user).
USER 1000:1000
CMD ["node_modules/.bin/next", "start"]
