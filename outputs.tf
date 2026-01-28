# ---------------------- Task - 1 ---------------------- SubTask - 2 ----------------------
output "vpc_id" {
  value       = aws_vpc.main.id
  description = "ID of the main VPC"
}

output "public_subnet_a_id" {
  value       = aws_subnet.public_a.id
  description = "ID of public subnet in AZ a"
}

output "public_subnet_b_id" {
  value       = aws_subnet.public_b.id
  description = "ID of public subnet in AZ b"
}

output "private_subnet_a_id" {
  value       = aws_subnet.private_a.id
  description = "ID of private subnet in AZ a"
}

output "private_subnet_b_id" {
  value       = aws_subnet.private_b.id
  description = "ID of private subnet in AZ b"
}

output "nat_gateway_id" {
  value       = aws_nat_gateway.nat.id
  description = "ID of the NAT Gateway"
}

output "internet_gateway_id" {
  value       = aws_internet_gateway.igw.id
  description = "ID of the Internet Gateway"
}

# ---------------------- Task - 1 ---------------------- SubTask - 3 ----------------------

output "bastion_public_ip" {
  value       = aws_instance.bastion.public_ip
  description = "Public IP of the bastion host for SSH access"
}

output "jenkins_private_ip" {
  value       = aws_instance.jenkins.private_ip
  description = "Private IP of Jenkins server"
}

output "app_private_ip" {
  value       = aws_instance.app.private_ip
  description = "Private IP of App server"
}

output "my_current_ip" {
  value       = chomp(data.http.myip.response_body)
  description = "Your current public IP used in security groups"
}

