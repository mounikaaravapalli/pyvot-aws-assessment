variable "region" {
  type    = string
  default = "us-east-1"
}
variable "project" {
  type    = string
  default = "pyvot-assessment"
}
variable "image_tag" {
  type    = string
  default = "assessment"
}
variable "initial_desired_count" {
  type    = number
  default = 0
}
variable "idle_minutes" {
  type    = number
  default = 15
}
variable "enable_nat_gateway" {
  type    = bool
  default = false
}
