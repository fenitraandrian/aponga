import { Router } from 'express';
import { authentifier } from '../middlewares/authentifier.js';
import { autoriser } from '../middlewares/autoriser.js';
import { repondreErreur, idValide } from '../http/outils.js';
import { quizPourApprenant, soumettreQuiz } from '../services/quiz.js';

const router = Router();

// GET /api/quiz/seance/:idSeance
router.get('/seance/:idSeance', authentifier, autoriser('exercices.soumettre'), async (req, res) => {
  const idSeance = idValide(req.params.idSeance);
  if (!idSeance) return res.status(400).json({ message: 'Séance invalide.' });
  try {
    res.json(await quizPourApprenant(req.utilisateur.id, idSeance));
  } catch (err) {
    repondreErreur(res, err);
  }
});

// POST /api/quiz/:idQuiz/reponses   body : { "reponses": { "12": [40, 41] } }
router.post('/:idQuiz/reponses', authentifier, autoriser('exercices.soumettre'), async (req, res) => {
  const idQuiz = idValide(req.params.idQuiz);
  if (!idQuiz) return res.status(400).json({ message: 'Quiz invalide.' });
  try {
    res.status(201).json(await soumettreQuiz(req.utilisateur.id, idQuiz, req.body?.reponses ?? {}));
  } catch (err) {
    repondreErreur(res, err);
  }
});

export default router;