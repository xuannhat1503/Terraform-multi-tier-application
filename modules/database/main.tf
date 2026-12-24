resource "aws_db_subnet_group" "this" {
  name       = "lab-db-subnets"
  subnet_ids = var.database_subnet_ids

  tags = { Name = "${var.project}-db-subnets" }
}

resource "aws_db_instance" "this" {
  identifier                  = "lab-db"
  engine                      = var.engine
  instance_class              = var.instance_class
  allocated_storage           = 20
  db_name                     = var.db_name
  username                    = var.username
  manage_master_user_password = true
  db_subnet_group_name        = aws_db_subnet_group.this.name
  vpc_security_group_ids      = [var.db_sg_id]
  publicly_accessible         = false
  multi_az                    = false
  skip_final_snapshot         = true

  tags = { Name = "${var.project}-db" }
}
