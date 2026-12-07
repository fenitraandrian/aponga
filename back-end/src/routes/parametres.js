import { Router } from 'express'
import { authentifier } from '../middlewares/authentifier.js'
import { autoriser } from '../middlewares/autoriser.js'
import { repondreErreur } from '../http/outils.js'
import { listerParametres, modifierParametre } from '../services/parametres.js'

const router = Router()
router.use(authentifier)

// GET /api/parametres
router.get('/', autoriser('parametres.gerer'), async (req, res) => {
  try {
    res.json({ parametres: await listerParametres() })
  } catch (err) {
    repondreErreur(res, err)
  }
})

// PUT /api/parametres/:cle  body : { valeur }
router.put('/:cle', autoriser('parametres.gerer'), async (req, res) => {
  if (req.body?.valeur === undefined) {
    return res.status(400).json({ message: 'La valeur est obligatoire.' })
  }
  try {
    res.json({ parametre: await modifierParametre(req.params.cle, req.body.valeur) })
  } catch (err) {
    repondreErreur(res, err)
  }
})

export default router