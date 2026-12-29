terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

provider "aws" {
  region = "eu-west-3"
}


data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_key_pair" "malea" {
  key_name   = "malea-karl"
  public_key = file("~/.ssh/vps_karl.pub")
}

resource "aws_security_group" "malea_api" {
  name        = "malea-api-sg"
  description = "Acces SSH au serveur Malea API"

  ingress {
    description = "SSH ouvert (runners GitHub Actions, IP variables)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Sortie libre (apt, telechargements)"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}


resource "aws_eip" "malea" {
  domain = "vpc"
  tags   = { Name = "malea-api" }
}

resource "aws_eip_association" "malea" {
  instance_id   = aws_instance.malea_api.id
  allocation_id = aws_eip.malea.id
}

resource "aws_instance" "malea_api" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.type_instance
  key_name               = aws_key_pair.malea.key_name
  vpc_security_group_ids = [aws_security_group.malea_api.id]

  user_data_replace_on_change = false
  user_data                   = <<-EOT
    #cloud-config
    package_update: true
    packages:
      - fail2ban
    write_files:
      - path: /etc/ssh/sshd_config.d/99-durcissement.conf
        content: |
          PasswordAuthentication no
          PermitRootLogin no
          KbdInteractiveAuthentication no
      - path: /etc/fail2ban/jail.d/sshd.local
        content: |
          [sshd]
          enabled = true
          maxretry = 5
          bantime = 1h
    runcmd:
      - systemctl restart ssh
      - systemctl enable --now fail2ban
  EOT

  tags = {
    Name = "malea-api"
  }
}

variable "mon_ip" {
  type        = string
  description = "IPv4 publique du poste autorisé en SSH."
  default     = "92.184.105.1"

}

variable "type_instance" {
  type        = string
  description = "Type d'instance EC2. t3.micro est couvert par le palier gratuit 12 mois."
  default     = "t3.micro"
}

output "ip" {
  value = aws_eip.malea.public_ip
}

output "commande_ssh" {
  value = "ssh -i ~/.ssh/vps_karl ubuntu@${aws_eip.malea.public_ip}"
}
