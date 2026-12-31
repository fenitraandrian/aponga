import { pool } from '../db.js';
import { ErreurMetier } from './pedagogie.js';

// Quiz d'une séance, pour un apprenant inscrit. Sans les bonnes réponses.
export async function quizPourApprenant(idUtilisateur, idSeance) {
  const acces = await pool.query(
    `SELECT q.id AS id_quiz, q.titre,
            (s.date_debut + (s.duree_minutes * INTERVAL '1 minute') <= NOW()) AS termine
       FROM quiz q
       JOIN seance s ON s.id = q.id_seance
       JOIN membre m ON m.id_utilisateur = $1
       JOIN inscription_seance i ON i.id_seance = s.id AND i.id_membre = m.id
      WHERE q.id_seance = $2`,
    [idUtilisateur, idSeance]
  );
  const ligne = acces.rows[0];
  if (!ligne) throw new ErreurMetier(404, 'Aucun quiz disponible pour cette séance.');
  if (!ligne.termine) throw new ErreurMetier(409, 'Le quiz sera disponible à la fin de la séance.');

  const { rows } = await pool.query(
    `SELECT q.id, q.enonce, q.type, c.id AS id_choix, c.libelle
       FROM quiz_question q
       JOIN quiz_choix c ON c.id_question = q.id
      WHERE q.id_quiz = $1
      ORDER BY q.ordre, q.id, c.ordre, c.id`,
    [ligne.id_quiz]
  );

  const questions = new Map();
  for (const r of rows) {
    if (!questions.has(r.id)) {
      questions.set(r.id, { id: r.id, enonce: r.enonce, type: r.type, choix: [] });
    }
    questions.get(r.id).choix.push({ id: r.id_choix, libelle: r.libelle });
  }

  return { id_quiz: ligne.id_quiz, titre: ligne.titre, questions: [...questions.values()] };
}

// Corrige et enregistre les réponses. `reponses` : { idQuestion: [idChoix, ...] }
export async function soumettreQuiz(idUtilisateur, idQuiz, reponses = {}) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const acces = await client.query(
      `SELECT m.id AS id_membre,
              (s.date_debut + (s.duree_minutes * INTERVAL '1 minute') <= NOW()) AS termine
         FROM quiz q
         JOIN seance s ON s.id = q.id_seance
         JOIN membre m ON m.id_utilisateur = $1
         JOIN inscription_seance i ON i.id_seance = s.id AND i.id_membre = m.id
        WHERE q.id = $2`,
      [idUtilisateur, idQuiz]
    );
    const a = acces.rows[0];
    if (!a) throw new ErreurMetier(403, "Vous n'êtes pas inscrit à la séance de ce quiz.");
    if (!a.termine) throw new ErreurMetier(409, 'Le quiz ne peut pas encore être rempli.');

    const dejaRepondu = await client.query(
      'SELECT 1 FROM quiz_reponse WHERE id_quiz = $1 AND id_membre = $2',
      [idQuiz, a.id_membre]
    );
    if (dejaRepondu.rows[0]) throw new ErreurMetier(409, 'Vous avez déjà répondu à ce quiz.');

    const { rows } = await client.query(
      `SELECT q.id AS id_question, c.id AS id_choix, c.est_correct
         FROM quiz_question q
         JOIN quiz_choix c ON c.id_question = q.id
        WHERE q.id_quiz = $1`,
      [idQuiz]
    );

    const questions = new Map();
    for (const r of rows) {
      if (!questions.has(r.id_question)) {
        questions.set(r.id_question, { tous: new Set(), bonnes: new Set() });
      }
      const q = questions.get(r.id_question);
      q.tous.add(r.id_choix);
      if (r.est_correct) q.bonnes.add(r.id_choix);
    }

    let score = 0;
    const retenus = [];
    for (const [idQuestion, q] of questions) {
      const choisis = [...new Set(reponses[idQuestion] ?? [])].map(Number);
      if (choisis.some((c) => !q.tous.has(c))) {
        throw new ErreurMetier(400, 'Une réponse ne correspond pas à la question.');
      }
      const juste =
        choisis.length === q.bonnes.size && choisis.every((c) => q.bonnes.has(c));
      if (juste) score++;
      retenus.push(...choisis);
    }

    const reponse = await client.query(
      `INSERT INTO quiz_reponse (id_quiz, id_membre, score, total)
       VALUES ($1, $2, $3, $4) RETURNING id`,
      [idQuiz, a.id_membre, score, questions.size]
    );
    for (const idChoix of retenus) {
      await client.query(
        'INSERT INTO quiz_reponse_choix (id_reponse, id_choix) VALUES ($1, $2)',
        [reponse.rows[0].id, idChoix]
      );
    }

    await client.query('COMMIT');
    return { score, total: questions.size };
  } catch (err) {
    await client.query('ROLLBACK');
    throw err;
  } finally {
    client.release();
  }
}