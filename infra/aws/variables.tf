variable "region" {
  type    = string
  default = "eu-west-1"
}

variable "allowed_origins" {
  description = "Browser origins allowed to upload via presigned URLs."
  type        = list(string)
  default = [
    "http://localhost:4280",
    "https://agreeable-dune-0a30ac610.8.azurestaticapps.net",
  ]
}
