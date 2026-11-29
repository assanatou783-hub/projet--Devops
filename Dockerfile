ARG NODE_VERSION=20

# ---------- Étape 1 : build ----------
FROM node:${NODE_VERSION}-alpine AS build
WORKDIR /app
COPY app/package*.json ./
RUN npm ci --omit=dev
COPY app/ .

# ---------- Étape 2 : image finale légère ----------
FROM node:${NODE_VERSION}-alpine
WORKDIR /app
ENV NODE_ENV=production
COPY --from=build /app .
EXPOSE 3000
USER node
CMD ["node", "server.js"]