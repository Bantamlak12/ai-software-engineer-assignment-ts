FROM node:25.8.0-slim

WORKDIR /app

COPY package.json ./

RUN npm install

COPY . .

CMD ["npm", "test"]
