import { pool } from '../db.js'

export async function listerNotifications(idUtilisateur) {
  const { rows } = await pool.query(
    `SELECT id, type, message, lien, lue, auteur, cree_le
     FROM notification WHERE id_utilisateur = $1
     ORDER BY cree_le DESC LIMIT 50`,
    [idUtilisateur]
  )
  const compte = await pool.query(
    'SELECT COUNT(*)::int AS n FROM notification WHERE id_utilisateur = $1 AND lue = FALSE',
    [idUtilisateur]
  )
  return { notifications: rows, nonLues: compte.rows[0].n }
}

export async function marquerLue(idNotification, idUtilisateur) {
  const { rowCount } = await pool.query(
    'UPDATE notification SET lue = TRUE WHERE id = $1 AND id_utilisateur = $2',
    [idNotification, idUtilisateur]
  )
  return rowCount > 0
}

export async function marquerToutesLues(idUtilisateur) {
  await pool.query(
    'UPDATE notification SET lue = TRUE WHERE id_utilisateur = $1 AND lue = FALSE',
    [idUtilisateur]
  )
}