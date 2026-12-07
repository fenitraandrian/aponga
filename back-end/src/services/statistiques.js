import { pool } from '../db.js'
import { ErreurMetier } from './pedagogie.js'

// Accepte uniquement des dates AAAA-MM-JJ, avec début avant fin
// MODIFICATION : début
export function periodeValide(du, au) {
  const format = /^\d{4}-\d{2}-\d{2}$/;
  if (typeof du !== 'string' || typeof au !== 'string') return false;
  if (!format.test(du) || !format.test(au)) return false;

  const debut = new Date(`${du}T00:00:00Z`);
  const fin = new Date(`${au}T00:00:00Z`);
  if (Number.isNaN(debut.getTime()) || Number.isNaN(fin.getTime())) return false;

  return debut.getTime() <= fin.getTime();
}
// MODIFICATION : fin

export async function effectifsParNiveau() {
  const { rows } = await pool.query(`
    SELECT n.id, n.nom AS niveau, COUNT(a.id_membre)::int AS apprenants
      FROM niveau n
      LEFT JOIN affectation_niveau a ON a.id_niveau = n.id AND a.date_fin IS NULL
     GROUP BY n.id, n.nom, n.ordre
     ORDER BY n.ordre`)
  return rows
}

export async function inscritsParSeance(du, au) {
  periodeValide(du, au)
  const { rows } = await pool.query(`
    SELECT s.id, s.date_debut, e.titre AS unite, s.capacite, COUNT(i.id)::int AS inscrits
      FROM seance s
      JOIN etude e ON e.id = s.id_etude
      LEFT JOIN inscription_seance i ON i.id_seance = s.id
     WHERE s.date_debut::date BETWEEN $1 AND $2
     GROUP BY s.id, s.date_debut, e.titre, s.capacite
     ORDER BY s.date_debut`, [du, au])
  return rows
}

export async function encaissementsParMois(du, au) {
  periodeValide(du, au)
  const { rows } = await pool.query(`
    SELECT TO_CHAR(p.cree_le, 'YYYY-MM') AS mois, n.nom AS niveau,
           COUNT(*)::int AS paiements, SUM(p.montant)::float AS total
      FROM paiement p
      JOIN niveau n ON n.id = p.id_niveau
     WHERE p.cree_le::date BETWEEN $1 AND $2
     GROUP BY mois, n.nom, n.ordre
     ORDER BY mois, n.ordre`, [du, au])
  return rows
}

// CSV pour Excel en français : séparateur « ; », BOM UTF-8 pour les accents
export function versCsv(lignes) {
  if (!lignes.length) return '\uFEFF'
  const colonnes = Object.keys(lignes[0])
  const echapper = (v) => `"${String(v ?? '').replace(/"/g, '""')}"`
  const corps = lignes.map((l) => colonnes.map((c) => echapper(l[c])).join(';'))
  return '\uFEFF' + [colonnes.join(';'), ...corps].join('\r\n')
}

