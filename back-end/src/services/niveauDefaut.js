// Affecte le niveau de plus petit ordre (« néant ») à un membre qui n'en a pas.
// À appeler dans la même transaction que la création du membre.
export async function affecterNiveauParDefaut(client, idMembre) {
  const { rows: actives } = await client.query(
    `SELECT 1 FROM affectation_niveau WHERE id_membre = $1 AND date_fin IS NULL`,
    [idMembre]
  )
  if (actives.length) return

  const { rows: [niveau] } = await client.query(
    `SELECT id FROM niveau ORDER BY ordre ASC LIMIT 1`
  )
  if (!niveau) throw new Error('Aucun niveau défini : impossible d’affecter un niveau par défaut.')

  await client.query(
    `INSERT INTO affectation_niveau (id_membre, id_niveau, date_debut)
     VALUES ($1, $2, CURRENT_DATE)`,
    [idMembre, niveau.id]
  )
}