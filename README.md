# techo-infra

Infraestructura como código en Terraform 1.17.2 (proveedor AWS 6.74.0) para desplegar Techo en AWS. Incluye módulos de red, base de datos RDS PostgreSQL 17, almacenamiento S3 y CloudFront, mensajería SNS y SQS con DLQ, secretos en Secrets Manager, balanceador ALB con autenticación OIDC contra Authelia, servicios ECS Fargate con una sola plantilla de task definition y funciones Lambda.

Este repo solo define y valida la infraestructura. Nada se aplica contra AWS ni requiere credenciales de AWS.

## Estructura

- Raíz: `versions.tf`, `variables.tf`, `main.tf`, `outputs.tf`.
- Ambientes: `environments/dev.tfvars`, `environments/staging.tfvars`, `environments/prod.tfvars`.
- Módulos propios en `modules/`: `red`, `base-datos`, `almacenamiento`, `mensajeria`, `secretos`, `balanceador`, `servicio-ecs` (con `task-definition.json.tftpl`) y `funciones`.
- Contratos de entrada en `openapi/`: `portal-api.openapi.json` y `admin-api.openapi.json`.

## Cómo se valida

Ejecuta la etapa `test` del `Dockerfile`:

```sh
docker build --target test -t techo/infra:test .
```

La etapa comprueba que los JSON de `openapi/` y los `.tfvars` de `environments/` sean válidos y ejecuta `terraform fmt -check -diff -recursive`, `terraform init -backend=false -input=false` y `terraform validate`.

## Licencia

Techo es un proyecto académico. Este repo se distribuye bajo la GNU General Public License versión 2, sin versiones posteriores (SPDX `GPL-2.0-only`). El texto completo está en [LICENSE](LICENSE).
