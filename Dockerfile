FROM node:20-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY tsconfig*.json vite.config.ts index.html ./
COPY src ./src
COPY public ./public
ARG VITE_SPOTIFY_CLIENT_ID
RUN npm run build

FROM mcr.microsoft.com/azurelinux/base/nginx:1.30.6-2-azl3.0.20261120
RUN set -eu; \
    package_version="$(rpm -q --qf '%{VERSION}-%{RELEASE}' nginx)"; \
    binary_version="$(nginx -v 2>&1 | sed -n 's/^nginx version: nginx\///p')"; \
    test "$binary_version" = "${package_version%%-*}" || { echo "NGINX binary and package versions differ" >&2; exit 1; }; \
    test "$(rpm --eval "%{lua:print(rpm.vercmp('$package_version', '1.30.6-2'))}")" -ge 0 || { echo "NGINX package $package_version is older than 1.30.6-2" >&2; exit 1; }; \
    echo "Verified NGINX $package_version"; \
    grep -Fx '    include /etc/nginx/nginx.conf.default;' /etc/nginx/nginx.conf; \
    sed -i 's|include /etc/nginx/nginx.conf.default;|include /etc/nginx/conf.d/*.conf;|' /etc/nginx/nginx.conf; \
    grep -Eq '^text/javascript[[:space:]]+js mjs;$' /etc/nginx/mime.types; \
    sed -i 's|^text/javascript[[:space:]]*js mjs;|application/javascript js mjs;|' /etc/nginx/mime.types; \
    mkdir -p /etc/nginx/conf.d /usr/share/nginx/html; \
    ln -sf /dev/stdout /var/log/nginx/access.log; \
    ln -sf /dev/stderr /var/log/nginx/error.log
COPY --from=builder /app/dist /usr/share/nginx/html
COPY nginx.conf /tmp/default.conf.template
COPY nginx-entrypoint.sh /usr/local/bin/nginx-entrypoint.sh
EXPOSE 80
ENV API_BACKEND_URL=http://multi-agent-api:3001
CMD ["sh", "/usr/local/bin/nginx-entrypoint.sh"]
