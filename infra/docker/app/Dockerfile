# =============================================================================
# Stage 1: builder
# Install dependensi dan build aplikasi TanStack Start / Nitro
# =============================================================================
FROM node:24-alpine AS builder
WORKDIR /app

# pnpm lewat corepack
RUN corepack enable && corepack prepare pnpm@10.33.0 --activate

# Dependensi native (argon2 butuh python3 + make + g++)
RUN apk add --no-cache python3 make g++

# Copy dependency manifest dulu supaya layer ini ter-cache bila tidak berubah
COPY package.json pnpm-lock.yaml ./

# Install SEMUA dependensi termasuk devDependencies (vite, tsx, drizzle-kit, dll.)
# NODE_ENV=development wajib agar pnpm tidak skip devDependencies
ENV NODE_ENV=development
RUN pnpm approve-builds argon2 && pnpm install --frozen-lockfile

# Copy seluruh source
COPY . .

# Variabel yang dibutuhkan saat build
ARG DATABASE_URL
ARG DMS_FILE_TOKEN_SECRET
ARG APP_URL=http://localhost:3103
ARG DMS_LOCAL_STORAGE_ROOT=/data/storage
ARG HOST=0.0.0.0
ARG PORT=3103

ENV DATABASE_URL=$DATABASE_URL \
    DMS_FILE_TOKEN_SECRET=$DMS_FILE_TOKEN_SECRET \
    APP_URL=$APP_URL \
    DMS_LOCAL_STORAGE_ROOT=$DMS_LOCAL_STORAGE_ROOT \
    HOST=$HOST \
    PORT=$PORT

RUN pnpm build

# =============================================================================
# Stage 2: runner
# Hanya hasil build + node_modules yang dibutuhkan runtime
# =============================================================================
FROM node:24-alpine AS runner
WORKDIR /app

# Buat folder storage dan logs
RUN mkdir -p /data/storage /app/logs

# Salin hasil build Nitro
COPY --from=builder /app/.output ./.output

EXPOSE 3103

CMD ["node", ".output/server/index.mjs"]
