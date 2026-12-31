import { pool } from '../db.js'
import { ErreurMetier } from './pedagogie.js'

// Retrouve l'identifiant du membre actif à partir de l'utilisateur connecté
async function membreActif(client, idUtilisateur) {
  const { rows } = await client.query(
    `SELECT id FROM membre WHERE id_utilisateur = $1 AND statut = 'actif'`,
    [idUtilisateur]
  )
  if (!rows[0]) throw new ErreurMetier(403, 'Aucun membre actif pour cet utilisateur.')
  return rows[0].id
}

// Liste des cours en vente, avec l'état pour l'apprenant connecté
export async function coursPourApprenant(idUtilisateur) {
  const client = await pool.connect()
  try {
    const idMembre = await membreActif(client, idUtilisateur)
    const { rows } = await client.query(
      `SELECT e.id, e.titre, e.description, e.prix,
              EXISTS (
                SELECT 1 FROM acces_cours a
                 WHERE a.id_membre = $1 AND a.id_formation = e.id
              ) AS acces,
              (
                SELECT d.statut FROM demande_achat_cours d
                 WHERE d.id_membre = $1 AND d.id_formation = e.id
                 ORDER BY d.cree_le DESC LIMIT 1
              ) AS statut_demande
         FROM etude e
        WHERE e.type_etude = 'formation' AND e.prix IS NOT NULL
        ORDER BY e.titre`,
      [idMembre]
    )
    return rows
  } finally {
    client.release()
  }
}

// Demandes envoyées par l'apprenant connecté
export async function mesDemandesAchat(idUtilisateur) {
  const client = await pool.connect()
  try {
    const idMembre = await membreActif(client, idUtilisateur)
    const { rows } = await client.query(
      `SELECT d.id, d.id_formation, e.titre AS titre_cours, d.montant,
              d.reference_transfert, d.statut, d.motif_rejet, d.cree_le, d.traite_le
         FROM demande_achat_cours d
         JOIN etude e ON e.id = d.id_formation
        WHERE d.id_membre = $1
        ORDER BY d.cree_le DESC`,
      [idMembre]
    )
    return rows
  } finally {
    client.release()
  }
}

// L'apprenant envoie une demande d'achat
export async function demanderAchatCours(idUtilisateur, { id_formation, montant, reference_transfert }) {
  const client = await pool.connect()
  try {
    await client.query('BEGIN')
    const idMembre = await membreActif(client, idUtilisateur)

    const { rows: [cours] } = await client.query(
      `SELECT id, titre, prix FROM etude
        WHERE id = $1 AND type_etude = 'formation'
        FOR SHARE`,
      [id_formation]
    )
    if (!cours) throw new ErreurMetier(404, 'Cours introuvable.')
    if (cours.prix == null) throw new ErreurMetier(409, "Ce cours n'est pas en vente.")

    const { rows: acces } = await client.query(
      `SELECT 1 FROM acces_cours WHERE id_membre = $1 AND id_formation = $2`,
      [idMembre, id_formation]
    )
    if (acces.length) throw new ErreurMetier(409, 'Vous avez déjà accès à ce cours.')

    const { rows: attente } = await client.query(
      `SELECT 1 FROM demande_achat_cours
        WHERE id_membre = $1 AND id_formation = $2 AND statut = 'en_attente'`,
      [idMembre, id_formation]
    )
    if (attente.length) throw new ErreurMetier(409, 'Une demande est déjà en attente pour ce cours.')

    if (montant < cours.prix) {
      throw new ErreurMetier(400, `Le montant doit être au moins ${cours.prix} Ar.`)
    }

    const { rows: [demande] } = await client.query(
      `INSERT INTO demande_achat_cours (id_membre, id_formation, montant, reference_transfert)
       VALUES ($1, $2, $3, $4)
       RETURNING id, id_formation, montant, reference_transfert, statut, cree_le`,
      [idMembre, id_formation, montant, reference_transfert]
    )

    await client.query('COMMIT')
    return demande
  } catch (err) {
    await client.query('ROLLBACK')
    throw err
  } finally {
    client.release()
  }
}

// Demandes à traiter, filtrées par statut (admin)
export async function listerDemandesAchat(statut = 'en_attente') {
  const { rows } = await pool.query(
    `SELECT d.id, d.id_membre, d.id_formation, e.titre AS titre_cours,
            d.montant, d.reference_transfert, d.statut, d.motif_rejet,
            d.cree_le, d.traite_le
       FROM demande_achat_cours d
       JOIN etude e ON e.id = d.id_formation
      WHERE d.statut = $1
      ORDER BY d.cree_le ASC`,
    [statut]
  )
  return rows
}

// Validation par l'admin : accorde l'accès au cours
export async function validerDemandeAchat(idDemande, idUtilisateurAdmin) {
  const client = await pool.connect()
  try {
    await client.query('BEGIN')

    const { rows: [demande] } = await client.query(
      `SELECT * FROM demande_achat_cours WHERE id = $1 FOR UPDATE`,
      [idDemande]
    )
    if (!demande) throw new ErreurMetier(404, 'Demande introuvable.')
    if (demande.statut !== 'en_attente') {
      throw new ErreurMetier(409, 'Cette demande a déjà été traitée.')
    }

    await client.query(
      `UPDATE demande_achat_cours
          SET statut = 'validee', traite_par = $2, traite_le = NOW()
        WHERE id = $1`,
      [idDemande, idUtilisateurAdmin]
    )

    await client.query(
      `INSERT INTO acces_cours (id_membre, id_formation, id_demande)
       VALUES ($1, $2, $3)
       ON CONFLICT (id_membre, id_formation) DO NOTHING`,
      [demande.id_membre, demande.id_formation, idDemande]
    )

    await client.query('COMMIT')
    return { id: idDemande, statut: 'validee' }
  } catch (err) {
    await client.query('ROLLBACK')
    throw err
  } finally {
    client.release()
  }
}

// Rejet par l'admin, avec un motif
export async function rejeterDemandeAchat(idDemande, idUtilisateurAdmin, motif) {
  const client = await pool.connect()
  try {
    await client.query('BEGIN')

    const { rows: [demande] } = await client.query(
      `SELECT statut FROM demande_achat_cours WHERE id = $1 FOR UPDATE`,
      [idDemande]
    )
    if (!demande) throw new ErreurMetier(404, 'Demande introuvable.')
    if (demande.statut !== 'en_attente') {
      throw new ErreurMetier(409, 'Cette demande a déjà été traitée.')
    }

    await client.query(
      `UPDATE demande_achat_cours
          SET statut = 'rejetee', motif_rejet = $2, traite_par = $3, traite_le = NOW()
        WHERE id = $1`,
      [idDemande, motif, idUtilisateurAdmin]
    )

    await client.query('COMMIT')
    return { id: idDemande, statut: 'rejetee' }
  } catch (err) {
    await client.query('ROLLBACK')
    throw err
  } finally {
    client.release()
  }
}