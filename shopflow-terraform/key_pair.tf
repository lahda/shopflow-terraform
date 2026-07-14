# ----------------------------------------------------------------------------
# Paire de clés SSH — créée MANUELLEMENT dans la console AWS (EC2 > Key Pairs).
# Terraform ne fait que la référencer via un data source, pour valider dès
# 'terraform plan' que le nom renseigné dans var.key_pair_name existe bien
# côté AWS (erreur explicite sinon, plutôt qu'un échec tardif au moment du
# 'terraform apply' des instances).
# ----------------------------------------------------------------------------

data "aws_key_pair" "shopflow" {
  key_name           = var.key_pair_name
  include_public_key = true
}
