# Build stage
FROM node:18-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .
RUN npm run build

# Production stage
FROM nginx:latest
COPY --from=build /app/dist /usr/share/nginx/html

# Create directories for runtime
RUN mkdir -p /var/cache/nginx /run && chmod 777 /var/cache/nginx /run

# Create a complete nginx.conf that runs workers as root
RUN printf '%s\n' \
  'user root;' \
  'worker_processes auto;' \
  'error_log /var/log/nginx/error.log notice;' \
  'pid /run/nginx.pid;' \
  '' \
  'events { worker_connections 1024; }' \
  '' \
  'http {' \
  '  include /etc/nginx/mime.types;' \
  '  default_type application/octet-stream;' \
  '  access_log /var/log/nginx/access.log combined;' \
  '  sendfile on;' \
  '  tcp_nopush on;' \
  '  tcp_nodelay on;' \
  '  keepalive_timeout 65;' \
  '  gzip on;' \
  '  include /etc/nginx/conf.d/*.conf;' \
  '}' > /etc/nginx/nginx.conf

# Remove the docker entrypoint to prevent user directive overwrites
RUN rm -rf /docker-entrypoint.sh /docker-entrypoint.d

# Override entrypoint completely
ENTRYPOINT []
CMD ["nginx", "-g", "daemon off;"]