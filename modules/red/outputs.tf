output "vpc_id" {
  value = aws_vpc.main.id
}

output "vpc_cidr" {
  value = aws_vpc.main.cidr_block
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "alb_security_group_id" {
  value = aws_security_group.alb.id
}

output "service_security_group_ids" {
  value = { for name, sg in aws_security_group.service : name => sg.id }
}

output "database_client_security_group_ids" {
  value = { for name in local.db_client_services : name => aws_security_group.service[name].id }
}

output "lambdas_security_group_id" {
  value = aws_security_group.lambdas.id
}
