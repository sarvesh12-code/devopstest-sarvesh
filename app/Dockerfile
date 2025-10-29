# Simple & small Node runtime
FROM node:20-alpine
WORKDIR /app
COPY package.json package-lock.json* ./
RUN npm ci --only=production || npm i --only=production
COPY . .
EXPOSE 3000
CMD ["npm", "start"]
