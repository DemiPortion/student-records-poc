FROM node:18-alpine
WORKDIR /app
COPY package*.json ./
RUN npm install --omit=dev
COPY . .
ENV APP_PORT=80
EXPOSE 80
CMD ["node", "index.js"]