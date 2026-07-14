# ----------------------------------------------------------------------------
# Outputs — affichés après 'terraform apply', réutilisables par Ansible
# ----------------------------------------------------------------------------

output "control_public_ip" {
  description = "IP publique du control node (null si deploy_control_node = false)"
  value       = one(aws_instance.control[*].public_ip)
  # aws_instance.control[*].public_ip : le "splat operator" (*) transforme la
  # ressource en LISTE de valeurs (0 ou 1 élément ici, selon 'count').
  # one(...) convertit cette liste en une valeur unique : null si la liste est
  # vide, la valeur elle-même si elle contient exactement un élément, ou une
  # erreur si elle en contient plusieurs. C'est le pattern sûr recommandé par
  # Terraform pour lire une ressource optionnelle pilotée par 'count' — contrairement
  # à un accès direct par index (aws_instance.control[0]), qui lèverait une
  # erreur "index out of range" si l'instance n'a pas été créée (count = 0).
}

output "web_public_ip" {
  description = "IP publique de l'instance web (frontend)"
  value       = aws_instance.web.public_ip
}

output "app_public_ip" {
  description = "IP publique de l'instance app (backend)"
  value       = aws_instance.app.public_ip
}

output "db_public_ip" {
  description = "IP publique de l'instance db (PostgreSQL)"
  value       = aws_instance.db.public_ip
}

output "ssh_config_snippet" {
  description = "Bloc à coller dans ~/.ssh/config pour te connecter directement avec 'ssh web', 'ssh app', etc."
  value = join("\n\n", compact([
    var.deploy_control_node ? "Host control\n    HostName ${one(aws_instance.control[*].public_ip)}\n    User ubuntu\n    IdentityFile ${var.ssh_private_key_path}" : "",
    "Host web\n    HostName ${aws_instance.web.public_ip}\n    User ubuntu\n    IdentityFile ${var.ssh_private_key_path}",
    "Host app\n    HostName ${aws_instance.app.public_ip}\n    User ubuntu\n    IdentityFile ${var.ssh_private_key_path}",
    "Host db\n    HostName ${aws_instance.db.public_ip}\n    User ubuntu\n    IdentityFile ${var.ssh_private_key_path}",
  ]))
  # compact(...) retire les éléments vides de la liste avant le join — utile
  # quand deploy_control_node = false, pour ne pas laisser un bloc "Host control"
  # vide/cassé dans le snippet généré.
}

output "ansible_inventory_yaml" {
  description = "Inventaire Ansible YAML prêt à l'emploi, généré à partir des IPs réelles"
  value = yamlencode({
    all = {
      children = merge(
        var.deploy_control_node ? {
          control = { hosts = { control = {} } }
        } : {},
        {
          web = { hosts = { web = {} } }
          app = { hosts = { app = {} } }
          db  = { hosts = { db = {} } }
        }
      )
    }
  })
}
