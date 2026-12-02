output "pet_name" {
  description = "Nom généré, lu depuis l'état partagé."
  value       = random_pet.demo.id
}
