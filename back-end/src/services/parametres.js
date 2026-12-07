import { pool } from '../db.js'
import { ErreurMetier } from './pedagogie.js'

export async function listerParametres() {
  const { rows } = await pool.query(
    'SELECT cle, valeur, type, libelle FROM parametre ORDER BY libelle'
  )
  return rows
}

// Lit un paramètre, converti selon son type. Les autres modules l'utiliseront ainsi.
export async function lireParametre(cle) {
  const { rows } = await pool.query('SELECT valeur, type FROM parametre WHERE cle = $1', [cle])
  if (!rows[0]) return null
  return rows[0].type === 'entier' ? Number(rows[0].valeur) : rows[0].valeur
}

export async function modifierParametre(cle, valeur) {
  const existant = await pool.query('SELECT type FROM parametre WHERE cle = $1', [cle])
  if (!existant.rows[0]) throw new ErreurMetier(404, 'Paramètre introuvable.')

  let valeurFinale = String(valeur ?? '').trim()
  if (existant.rows[0].type === 'entier') {
    const n = Number(valeurFinale)
    if (!Number.isInteger(n) || n < 0) {
      throw new ErreurMetier(400, 'Ce paramètre doit être un entier positif ou nul.')
    }
    valeurFinale = String(n)
  }

  const { rows } = await pool.query(
    `UPDATE parametre SET valeur = $2, modifie_le = NOW()
     WHERE cle = $1
     RETURNING cle, valeur, type, libelle`,
    [cle, valeurFinale]
  )
  return rows[0]
}