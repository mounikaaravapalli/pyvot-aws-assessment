FROM node:20-alpine AS build
WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci --legacy-peer-deps

COPY . .
RUN NX_NO_CLOUD=true npx nx build demo --configuration=production --skip-nx-cache

FROM nginx:1.27-alpine

COPY docker/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/dist/apps/demo /usr/share/nginx/html

EXPOSE 8080