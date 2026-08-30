FROM node:20-bullseye-slim AS build
WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci --legacy-peer-deps

COPY . .
RUN npx prisma generate
RUN NX_NO_CLOUD=true npx nx build api --configuration=production --skip-nx-cache

FROM node:20-bullseye-slim
WORKDIR /app

ENV NODE_ENV=production
ENV PORT=3000

COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/dist/apps/api ./dist/apps/api
COPY --from=build /app/apps/api/src/prisma ./apps/api/src/prisma
COPY --from=build /app/package.json ./package.json

USER node
EXPOSE 3000

CMD ["node", "dist/apps/api/main.js"]