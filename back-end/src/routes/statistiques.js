import { Router } from 'express'
import { authentifier } from '../middlewares/authentifier.js'
import { autoriser } from '../middlewares/autoriser.js'
import { repondreErreur } from '../http/outils.js'
import {
  effectifsParNiveau,
  inscritsParSeance,
  encaissementsParMois,
  versCsv,
  periodeValide,
} from '../services/statistiques.js'
import { genererPdf } from '../services/statistiquesPdf.js';


const router = Router()
router.use(authentifier)

// GET /api/statistiques/effectifs
router.get('/effectifs', autoriser('statistiques.lire'), async (req, res) => {
  try {
    res.json({ lignes: await effectifsParNiveau() })
  } catch (err) {
    repondreErreur(res, err)
  }
})

// GET /api/statistiques/seances?du=AAAA-MM-JJ&au=AAAA-MM-JJ
router.get('/seances', autoriser('statistiques.lire'), async (req, res) => {
  try {
    res.json({ lignes: await inscritsParSeance(req.query.du, req.query.au) })
  } catch (err) {
    repondreErreur(res, err)
  }
})

// GET /api/statistiques/finances?du=AAAA-MM-JJ&au=AAAA-MM-JJ
router.get('/finances', autoriser('statistiques.lire'), async (req, res) => {
  try {
    res.json({ lignes: await encaissementsParMois(req.query.du, req.query.au) })
  } catch (err) {
    repondreErreur(res, err)
  }
})

// GET /api/statistiques/export/:etat?du=...&au=...  (téléchargement CSV)
router.get('/export/:etat', autoriser('statistiques.lire'), async (req, res) => {
  const { du, au } = req.query
  try {
    let lignes
    if (req.params.etat === 'effectifs') lignes = await effectifsParNiveau()
    else if (req.params.etat === 'seances') lignes = await inscritsParSeance(du, au)
    else if (req.params.etat === 'finances') lignes = await encaissementsParMois(du, au)
    else return res.status(404).json({ message: 'État inconnu.' })

    res.attachment(`${req.params.etat}-${du ?? 'tout'}-${au ?? ''}.csv`)
    res.send(versCsv(lignes))
  } catch (err) {
    repondreErreur(res, err)
  }
})


// (route PDF)
router.get('/pdf/:etat', autoriser('statistiques.lire'), async (req, res) => {
  try {
    const { etat } = req.params;
    const { du, au } = req.query;

    if (!periodeValide(du, au)) {
      return res.status(400).json({ message: 'Période invalide' });
    }

    let lignes;
    if (etat === 'effectifs') lignes = await effectifsParNiveau();
    else if (etat === 'seances') lignes = await inscritsParSeance(du, au);
    else if (etat === 'finances') lignes = await encaissementsParMois(du, au);
    else return res.status(404).json({ message: 'État inconnu' });

    const pdf = await genererPdf({ etat, du, au, lignes });
    res.type('application/pdf');
    res.attachment(`${etat}-${du}-${au}.pdf`);
    res.send(pdf);
  } catch (err) {
    repondreErreur(res, err);
  }
});

export default router