variable "project" {
  type = string
}
variable "database_subnet_ids" {
  type = list(string)
}
variable "db_sg_id" {
  type = string
}
variable "engine" {
  type    = string
  default = "postgres"
}
variable "instance_class" {
  type    = string
  default = "db.t3.micro"
}
variable "db_name" {
  type = string
}
variable "username" {
  type = string
}
