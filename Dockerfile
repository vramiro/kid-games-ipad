FROM nginxinc/nginx-unprivileged:alpine

COPY <<'CONF' /etc/nginx/conf.d/default.conf
server {
    listen 8080;
    root /srv/site;
    index index.html;
    server_tokens off;
    # TLS terminates at Scaleway: keep redirects relative (no http://host:8080/...)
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

    # Serves /404.html if present, nginx's default page otherwise
    error_page 404 /404.html;
}
CONF

# Own docroot: the base image welcome page in /usr/share/nginx/html is never served
COPY . /srv/site
EXPOSE 8080
