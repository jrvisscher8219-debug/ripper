
# Minimal Node image
FROM node:20-alpine

WORKDIR /app
COPY package*.json ./
RUN npm ci

COPY . .

# Build (SvelteKit static + node adapter default)
RUN npm run build

ENV PORT=3000 HOST=0.0.0.0
EXPOSE 3000
CMD ["npm", "run", "preview", "--", "--host"]
