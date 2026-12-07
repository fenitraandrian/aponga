import { Router } from 'express';
// reprends les imports d'autoriser et repondreErreur de routes/statistiques.js
import { authentifier } from '../middlewares/authentifier.js';
import { autoriser } from '../middlewares/autoriser.js';
import { repondreErreur } from '../http/outils.js';
import { indicateursCles, monTableau } from '../services/tableauBord.js';

const router = Router();

router.get('/indicateurs', authentifier, autoriser('statistiques.lire'), async (req, res) => {
  try {
    res.json(await indicateursCles());
  } catch (err) {
    repondreErreur(res, err);
  }
});

// MODIFICATION : début (route indicateurs)
// Pour l'instant réservé aux administrateurs ; les autres rôles viendront avec la partie 3.
router.get('/indicateurs', autoriser('statistiques.lire'), async (req, res) => {
  try {
    res.json(await indicateursCles());
  } catch (err) {
    repondreErreur(res, err);
  }
});

router.get('/mon-tableau', authentifier, async (req, res) => {
  try {
    res.json(await monTableau(req.utilisateur.id));
  } catch (err) {
    repondreErreur(res, err);
  }
});

export default router;