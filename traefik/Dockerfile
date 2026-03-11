# Traefik gateway image for Azure Container Apps
ARG TRAEFIK_VERSION=v3.0
FROM traefik:${TRAEFIK_VERSION} AS traefik_upstream

FROM alpine:3.19

ENV TRAEFIK_CONFIG_DIR=/etc/traefik \
    TRAEFIK_DYNAMIC_DIR=/etc/traefik/dynamic \
    TRAEFIK_DYNAMIC_TEMPLATE=/etc/traefik/dynamic/dynamic.yml.tmpl

RUN apk add --no-cache ca-certificates gettext bash \
    && mkdir -p ${TRAEFIK_DYNAMIC_DIR}

ENV FRONTEND_INTERNAL_URL=http://frontend:80
ENV BACKEND_INTERNAL_URL=http://backend:8000

COPY --from=traefik_upstream /usr/local/bin/traefik /usr/local/bin/traefik

COPY traefik.yaml ${TRAEFIK_CONFIG_DIR}/traefik.yml
COPY dynamic/dynamic.yml.tmpl ${TRAEFIK_DYNAMIC_TEMPLATE}
COPY entrypoint.sh ./entrypoint.sh

RUN chmod +x /entrypoint.sh

EXPOSE 80
ENTRYPOINT ["/entrypoint.sh"]
CMD ["traefik"]
