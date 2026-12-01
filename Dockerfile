FROM python:3.12.16-slim-bookworm AS assets-check

WORKDIR /workspace
COPY variables.tf ./
COPY environments/ ./environments/
COPY openapi/ ./openapi/

RUN python3 -c "import json, pathlib, re; \
    declared = set(re.findall(r'variable\s+\"([A-Za-z0-9_-]+)\"', pathlib.Path('variables.tf').read_text(encoding='utf-8'))); \
    [json.loads(pathlib.Path(p).read_text(encoding='utf-8'))['openapi'] for p in ('openapi/portal-api.openapi.json', 'openapi/admin-api.openapi.json')]; \
    tfvars = ('environments/dev.tfvars', 'environments/staging.tfvars', 'environments/prod.tfvars'); \
    assert all(pathlib.Path(p).is_file() for p in tfvars); \
    assigned = {p: set(re.findall(r'^([A-Za-z0-9_-]+)\s*=', pathlib.Path(p).read_text(encoding='utf-8'), re.M)) for p in tfvars}; \
    unknown = {p: sorted(keys - declared) for p, keys in assigned.items() if keys - declared}; \
    assert not unknown, f'Variables no declaradas: {unknown}'; \
    print('OpenAPI JSON y archivos tfvars verificados')" > /tmp/assets-ok

FROM hashicorp/terraform:1.17.2 AS test

WORKDIR /workspace
COPY --from=assets-check /tmp/assets-ok /tmp/assets-ok
COPY main.tf variables.tf outputs.tf versions.tf ./
COPY environments/ ./environments/
COPY modules/ ./modules/
COPY openapi/ ./openapi/

RUN terraform fmt -check -diff -recursive \
 && terraform init -backend=false -input=false \
 && terraform validate

FROM hashicorp/terraform:1.17.2 AS runtime

RUN adduser -D -u 10001 techo
WORKDIR /workspace
COPY --chown=techo:techo main.tf variables.tf outputs.tf versions.tf ./
COPY --chown=techo:techo environments/ ./environments/
COPY --chown=techo:techo modules/ ./modules/
COPY --chown=techo:techo openapi/ ./openapi/

USER techo
ENTRYPOINT ["terraform"]
CMD ["version"]
