resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.name_prefix}-vpc"
  }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.name_prefix}-igw"
  }
}

resource "aws_subnet" "public" {
  count = length(var.public_subnet_cidrs)

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = false

  tags = {
    Name = "${var.name_prefix}-public-${count.index + 1}"
  }
}

resource "aws_subnet" "private" {
  count = length(var.private_subnet_cidrs)

  vpc_id            = aws_vpc.main.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = var.availability_zones[count.index]

  tags = {
    Name = "${var.name_prefix}-private-${count.index + 1}"
  }
}

resource "aws_eip" "nat" {
  domain = "vpc"

  tags = {
    Name = "${var.name_prefix}-nat-eip"
  }
}

resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = {
    Name = "${var.name_prefix}-nat"
  }

  depends_on = [aws_internet_gateway.main]
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${var.name_prefix}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  count = length(aws_subnet.public)

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main.id
  }

  tags = {
    Name = "${var.name_prefix}-private-rt"
  }
}

resource "aws_route_table_association" "private" {
  count = length(aws_subnet.private)

  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}

locals {
  service_names = toset([
    "portal-api",
    "admin-api",
    "contracts",
    "payments",
    "maintenance",
    "bot",
    "notifications",
    "authelia",
    "lldap",
  ])

  db_client_services = toset([
    "contracts",
    "payments",
    "maintenance",
    "bot",
    "notifications",
  ])
}

resource "aws_security_group" "alb" {
  name        = "${var.name_prefix}-alb-sg"
  description = "Application Load Balancer"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.name_prefix}-alb-sg"
  }
}

resource "aws_security_group" "service" {
  for_each = local.service_names

  name        = "${var.name_prefix}-${each.key}-sg"
  description = "ECS service ${each.key}"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.name_prefix}-${each.key}-sg"
  }
}

resource "aws_security_group" "lambdas" {
  name        = "${var.name_prefix}-lambdas-sg"
  description = "Lambda functions"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "${var.name_prefix}-lambdas-sg"
  }
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  for_each = toset(var.alb_ingress_cidrs)

  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = each.value
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "alb_to_portal_api" {
  security_group_id            = aws_security_group.alb.id
  referenced_security_group_id = aws_security_group.service["portal-api"].id
  from_port                    = 8101
  to_port                      = 8101
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "alb_to_admin_api" {
  security_group_id            = aws_security_group.alb.id
  referenced_security_group_id = aws_security_group.service["admin-api"].id
  from_port                    = 8102
  to_port                      = 8102
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "alb_to_authelia" {
  security_group_id            = aws_security_group.alb.id
  referenced_security_group_id = aws_security_group.service["authelia"].id
  from_port                    = 9091
  to_port                      = 9091
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "alb_oidc_https" {
  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "portal_api_from_alb" {
  security_group_id            = aws_security_group.service["portal-api"].id
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 8101
  to_port                      = 8101
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "portal_api_from_bot" {
  security_group_id            = aws_security_group.service["portal-api"].id
  referenced_security_group_id = aws_security_group.service["bot"].id
  from_port                    = 8101
  to_port                      = 8101
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "admin_api_from_alb" {
  security_group_id            = aws_security_group.service["admin-api"].id
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 8102
  to_port                      = 8102
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "authelia_from_alb" {
  security_group_id            = aws_security_group.service["authelia"].id
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = 9091
  to_port                      = 9091
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "lldap_ldap_from_authelia" {
  security_group_id            = aws_security_group.service["lldap"].id
  referenced_security_group_id = aws_security_group.service["authelia"].id
  from_port                    = 3890
  to_port                      = 3890
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "lldap_graphql_from_admin_api" {
  security_group_id            = aws_security_group.service["lldap"].id
  referenced_security_group_id = aws_security_group.service["admin-api"].id
  from_port                    = 17170
  to_port                      = 17170
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "lldap_graphql_from_notifications" {
  security_group_id            = aws_security_group.service["lldap"].id
  referenced_security_group_id = aws_security_group.service["notifications"].id
  from_port                    = 17170
  to_port                      = 17170
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "contracts_from_callers" {
  for_each = toset(["portal-api", "admin-api", "payments", "maintenance"])

  security_group_id            = aws_security_group.service["contracts"].id
  referenced_security_group_id = aws_security_group.service[each.key].id
  from_port                    = 8201
  to_port                      = 8201
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "payments_from_services" {
  for_each = toset(["portal-api", "admin-api"])

  security_group_id            = aws_security_group.service["payments"].id
  referenced_security_group_id = aws_security_group.service[each.key].id
  from_port                    = 8202
  to_port                      = 8202
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "payments_from_lambdas" {
  security_group_id            = aws_security_group.service["payments"].id
  referenced_security_group_id = aws_security_group.lambdas.id
  from_port                    = 8202
  to_port                      = 8202
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "maintenance_from_services" {
  for_each = toset(["portal-api", "admin-api"])

  security_group_id            = aws_security_group.service["maintenance"].id
  referenced_security_group_id = aws_security_group.service[each.key].id
  from_port                    = 8203
  to_port                      = 8203
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "bot_from_services" {
  for_each = toset(["portal-api", "notifications"])

  security_group_id            = aws_security_group.service["bot"].id
  referenced_security_group_id = aws_security_group.service[each.key].id
  from_port                    = 8301
  to_port                      = 8301
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "services_https" {
  for_each = local.service_names

  security_group_id = aws_security_group.service[each.key].id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "db_clients_postgres" {
  for_each = local.db_client_services

  security_group_id = aws_security_group.service[each.key].id
  cidr_ipv4         = var.vpc_cidr
  from_port         = 5432
  to_port           = 5432
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "portal_api_to_contracts" {
  security_group_id            = aws_security_group.service["portal-api"].id
  referenced_security_group_id = aws_security_group.service["contracts"].id
  from_port                    = 8201
  to_port                      = 8201
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "portal_api_to_payments" {
  security_group_id            = aws_security_group.service["portal-api"].id
  referenced_security_group_id = aws_security_group.service["payments"].id
  from_port                    = 8202
  to_port                      = 8202
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "portal_api_to_maintenance" {
  security_group_id            = aws_security_group.service["portal-api"].id
  referenced_security_group_id = aws_security_group.service["maintenance"].id
  from_port                    = 8203
  to_port                      = 8203
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "portal_api_to_bot" {
  security_group_id            = aws_security_group.service["portal-api"].id
  referenced_security_group_id = aws_security_group.service["bot"].id
  from_port                    = 8301
  to_port                      = 8301
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "admin_api_to_contracts" {
  security_group_id            = aws_security_group.service["admin-api"].id
  referenced_security_group_id = aws_security_group.service["contracts"].id
  from_port                    = 8201
  to_port                      = 8201
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "admin_api_to_payments" {
  security_group_id            = aws_security_group.service["admin-api"].id
  referenced_security_group_id = aws_security_group.service["payments"].id
  from_port                    = 8202
  to_port                      = 8202
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "admin_api_to_maintenance" {
  security_group_id            = aws_security_group.service["admin-api"].id
  referenced_security_group_id = aws_security_group.service["maintenance"].id
  from_port                    = 8203
  to_port                      = 8203
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "admin_api_to_lldap" {
  security_group_id            = aws_security_group.service["admin-api"].id
  referenced_security_group_id = aws_security_group.service["lldap"].id
  from_port                    = 17170
  to_port                      = 17170
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "payments_to_contracts" {
  security_group_id            = aws_security_group.service["payments"].id
  referenced_security_group_id = aws_security_group.service["contracts"].id
  from_port                    = 8201
  to_port                      = 8201
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "maintenance_to_contracts" {
  security_group_id            = aws_security_group.service["maintenance"].id
  referenced_security_group_id = aws_security_group.service["contracts"].id
  from_port                    = 8201
  to_port                      = 8201
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "bot_to_portal_api" {
  security_group_id            = aws_security_group.service["bot"].id
  referenced_security_group_id = aws_security_group.service["portal-api"].id
  from_port                    = 8101
  to_port                      = 8101
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "notifications_to_bot" {
  security_group_id            = aws_security_group.service["notifications"].id
  referenced_security_group_id = aws_security_group.service["bot"].id
  from_port                    = 8301
  to_port                      = 8301
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "notifications_to_lldap" {
  security_group_id            = aws_security_group.service["notifications"].id
  referenced_security_group_id = aws_security_group.service["lldap"].id
  from_port                    = 17170
  to_port                      = 17170
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "notifications_smtp_tls" {
  security_group_id = aws_security_group.service["notifications"].id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 587
  to_port           = 587
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "authelia_to_lldap" {
  security_group_id            = aws_security_group.service["authelia"].id
  referenced_security_group_id = aws_security_group.service["lldap"].id
  from_port                    = 3890
  to_port                      = 3890
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "lambdas_to_payments" {
  security_group_id            = aws_security_group.lambdas.id
  referenced_security_group_id = aws_security_group.service["payments"].id
  from_port                    = 8202
  to_port                      = 8202
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "lambdas_https" {
  security_group_id = aws_security_group.lambdas.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}
