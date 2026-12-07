FROM nginxinc/nginx-unprivileged:1.27-alpine

COPY <<'CONF' /etc/nginx/conf.d/default.conf
server {
    listen 8080;
    root /usr/share/nginx/html;
    index index.html;
    server_tokens off;
    # TLS is terminated by Scaleway: keep redirects relative (no http://host:8080/...)
    absolute_redirect off;

    gzip on;
    gzip_types text/css application/javascript application/json image/svg+xml;

    location / {
        try_files $uri $uri/ =404;
        add_header Cache-Control "public, max-age=86400";
    }

    # HTML always revalidated so a deploy shows up on the iPad right away
    location ~* \.html?$ {
        add_header Cache-Control "no-cache";
    }
}
CONF

COPY . /usr/share/nginx/html
EXPOSE 8080
