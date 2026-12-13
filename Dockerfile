FROM nginx:1.27-alpine

LABEL org.opencontainers.image.title="ops-web"
LABEL org.opencontainers.image.description="Jenkins and Docker Compose CI/CD demo"

COPY nginx/default.conf /etc/nginx/conf.d/default.conf
COPY web/ /usr/share/nginx/html/

RUN nginx -t

EXPOSE 80

HEALTHCHECK --interval=10s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1/health | grep -qx ok || exit 1
