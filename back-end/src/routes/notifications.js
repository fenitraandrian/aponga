import { Router } from 'express'
import { authentifier } from '../middlewares/authentifier.js'
import { repondreErreur, idValide } from '../http/outils.js'
import { listerNotifications, marquerLue, marquerToutesLues } from '../services/notifications.js'

const router = Router()
router.use(authentifier)

// GET /api/notifications : les 50 dernières, et le nombre non lues
router.get('/', async (req, res) => {
  try {
    res.json(await listerNotifications(req.utilisateur.id))
  } catch (err) {
    repondreErreur(res, err)
  }
})

// PUT /api/notifications/tout-lu
router.put('/tout-lu', async (req, res) => {
  try {
    await marquerToutesLues(req.utilisateur.id)
    res.json({ ok: true })
  } catch (err) {
    repondreErreur(res, err)
  }
})

// PUT /api/notifications/:id/lu
router.put('/:id/lu', async (req, res) => {
  const id = idValide(req.params.id)
  if (!id) return res.status(400).json({ message: 'Identifiant invalide.' })
  try {
    if (!(await marquerLue(id, req.utilisateur.id))) {
      return res.status(404).json({ message: 'Notification introuvable.' })
    }
    res.json({ ok: true })
  } catch (err) {
    repondreErreur(res, err)
  }
})

export default router