import { pool } from '../db.js'

// MODIFICATION : début (service indicateurs)
// Une seule requête pour les six indicateurs.
export async function indicateursCles() {
  const { rows } = await pool.query(`
    SELECT
      (SELECT COUNT(*)::int
         FROM affectation_niveau
        WHERE date_fin IS NULL)                                   AS apprenants_actifs,

      (SELECT COUNT(*)::int
         FROM seance
        WHERE date_debut >= NOW())                                AS seances_a_venir,

      (SELECT COUNT(*)::int
         FROM inscription_seance i
         JOIN seance s ON s.id = i.id_seance
        WHERE date_trunc('month', s.date_debut) = date_trunc('month', NOW())) AS inscriptions_du_mois,

      (SELECT COALESCE(SUM(montant), 0)::float
         FROM paiement
        WHERE date_trunc('month', cree_le AT TIME ZONE 'Indian/Antananarivo')
            = date_trunc('month', NOW() AT TIME ZONE 'Indian/Antananarivo')) AS encaissements_du_mois,

      (SELECT COUNT(*)::int
         FROM depot
        WHERE statut = 'soumis')                                  AS depots_a_valider,

      (SELECT COUNT(*)::int
         FROM abonnement a
        WHERE a.date_fin BETWEEN NOW() AND NOW() + INTERVAL '7 days'
          AND NOT EXISTS (
            SELECT 1 FROM abonnement b
             WHERE b.id_membre = a.id_membre
               AND b.id_niveau = a.id_niveau
               AND b.date_fin > a.date_fin
          ))                                                      AS abonnements_expirant
  `);
  return rows[0];
}

// MODIFICATION : début (tableau par rôle)
const PRIORITE = ['administrateur', 'formateur', 'apprenant'];

async function rolesDe(idUtilisateur) {
  const { rows } = await pool.query(`
    SELECT r.code
      FROM membre m
      JOIN membre_role mr ON mr.id_membre = m.id
      JOIN role r ON r.id = mr.id_role
     WHERE m.id_utilisateur = $1`, [idUtilisateur]);
  return rows.map((r) => r.code);
}

async function tableauFormateur(idUtilisateur) {
  const { rows } = await pool.query(`
    SELECT
      (SELECT COUNT(*)::int FROM seance s
        WHERE s.id_enseignant = m.id AND s.date_debut >= NOW())                       AS seances_a_venir,
      (SELECT COUNT(DISTINCT i.id_membre)::int FROM inscription_seance i
         JOIN seance s ON s.id = i.id_seance
        WHERE s.id_enseignant = m.id AND s.date_debut >= NOW())                       AS apprenants_a_venir,
      (SELECT COUNT(*)::int FROM depot d
         JOIN consigne c ON c.id = d.id_consigne
         JOIN seance s ON s.id = c.id_seance
        WHERE s.id_enseignant = m.id AND d.statut = 'soumis')                         AS depots_a_corriger
      FROM membre m
     WHERE m.id_utilisateur = $1`, [idUtilisateur]);
  const ind = rows[0] ?? {};

  const { rows: prochaines } = await pool.query(`
    SELECT e.titre AS titre, s.date_debut AS date
      FROM seance s
      JOIN etude e ON e.id = s.id_etude
      JOIN membre m ON m.id = s.id_enseignant
     WHERE m.id_utilisateur = $1 AND s.date_debut >= NOW()
     ORDER BY s.date_debut
     LIMIT 5`, [idUtilisateur]);

  return {
    role: 'formateur',
    cartes: [
      { libelle: 'Séances à venir', valeur: ind.seances_a_venir ?? 0 },
      { libelle: 'Apprenants à venir', valeur: ind.apprenants_a_venir ?? 0 },
      { libelle: 'Dépôts à corriger', valeur: ind.depots_a_corriger ?? 0 },
    ],
    prochaines,
  };
}

async function tableauApprenant(idUtilisateur) {
  const { rows } = await pool.query(`
    SELECT
      (SELECT COUNT(*)::int FROM consigne c
         JOIN inscription_seance i ON i.id_seance = c.id_seance
         JOIN membre m ON m.id = i.id_membre
        WHERE m.id_utilisateur = $1
          AND NOT EXISTS (
            SELECT 1 FROM depot d WHERE d.id_consigne = c.id AND d.id_membre = m.id
          ))                                                                          AS exercices_a_rendre,
      (SELECT json_agg(json_build_object('niveau', n.nom, 'reste', ss.reste)
                       ORDER BY n.ordre)
         FROM solde_seance ss
         JOIN niveau n ON n.id = ss.id_niveau
         JOIN membre m ON m.id = ss.id_membre
        WHERE m.id_utilisateur = $1)                                                  AS soldes,
      (SELECT MAX(a.date_fin) FROM abonnement a
         JOIN membre m ON m.id = a.id_membre
        WHERE m.id_utilisateur = $1 AND a.date_fin >= CURRENT_DATE)                   AS abonnement_fin`,
    [idUtilisateur]);
  const ind = rows[0] ?? {};

  const { rows: prochaines } = await pool.query(`
    SELECT e.titre AS titre, s.date_debut AS date
      FROM inscription_seance i
      JOIN seance s ON s.id = i.id_seance
      JOIN etude e ON e.id = s.id_etude
      JOIN membre m ON m.id = i.id_membre
     WHERE m.id_utilisateur = $1 AND s.date_debut >= NOW()
     ORDER BY s.date_debut
     LIMIT 5`, [idUtilisateur]);

  const cartes = [
    { libelle: 'Exercices à rendre', valeur: ind.exercices_a_rendre ?? 0 },
    {
      libelle: 'Abonnement',
      valeur: ind.abonnement_fin
        ? `valable jusqu'au ${new Date(ind.abonnement_fin).toLocaleDateString('fr-FR')}`
        : 'Aucun abonnement actif',
    },
  ];
  for (const s of ind.soldes ?? []) {
    cartes.push({ libelle: `Séances restantes (${s.niveau})`, valeur: s.reste });
  }

  return { role: 'apprenant', cartes, prochaines };
}

export async function monTableau(idUtilisateur) {
  const roles = await rolesDe(idUtilisateur);
  const role = PRIORITE.find((r) => roles.includes(r)) ?? 'aucun';
  if (role === 'formateur') return tableauFormateur(idUtilisateur);
  if (role === 'apprenant') return tableauApprenant(idUtilisateur);
  return { role, cartes: [], prochaines: [] };
}
// MODIFICATION : fin (tableau par rôle)