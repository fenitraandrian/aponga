import { Router } from 'express'
import { authentifier } from '../middlewares/authentifier.js'
import { autoriser } from '../middlewares/autoriser.js'
import { repondreErreur, idValide } from '../http/outils.js'
import {
  coursPourApprenant,
  mesDemandesAchat,
  demanderAchatCours,
  listerDemandesAchat,
  validerDemandeAchat,
  rejeterDemandeAchat,
} from '../services/achats.js'

const router = Router()
router.use(authentifier)

// ----- Apprenant -----

// GET /api/achats/cours
router.get('/cours', autoriser('inscriptions.soi'), async (req, res) => {
  try {
    const cours = await coursPourApprenant(req.utilisateur.id)
    res.json({ cours })
  } catch (err) {
    repondreErreur(res, err)
  }
})

// GET /api/achats/mes-demandes
router.get('/mes-demandes', autoriser('inscriptions.soi'), async (req, res) => {
  try {
    const demandes = await mesDemandesAchat(req.utilisateur.id)
    res.json({ demandes })
  } catch (err) {
    repondreErreur(res, err)
  }
})

// POST /api/achats/demandes  { id_formation, montant, reference_transfert }
router.post('/demandes', autoriser('inscriptions.soi'), async (req, res) => {
  const corps = req.body ?? {}
  const idFormation = idValide(corps.id_formation)
  const montant = Number(corps.montant)
  const reference = typeof corps.reference_transfert === 'string'
    ? corps.reference_transfert.trim()
    : ''

  if (!idFormation) return res.status(400).json({ message: 'Cours invalide.' })
  if (!Number.isInteger(montant) || montant <= 0) {
    return res.status(400).json({ message: 'Montant invalide.' })
  }
  if (!reference || reference.length > 100) {
    return res.status(400).json({ message: 'Référence du transfert requise (100 caractères max).' })
  }

  try {
    const demande = await demanderAchatCours(req.utilisateur.id, {
      id_formation: idFormation,
      montant,
      reference_transfert: reference,
    })
    res.status(201).json({ demande })
  } catch (err) {
    repondreErreur(res, err)
  }
})

// ----- Administrateur -----

// GET /api/achats/demandes?statut=en_attente
router.get('/demandes', autoriser('paiements.gerer'), async (req, res) => {
  const statut = ['en_attente', 'validee', 'rejetee'].includes(req.query.statut)
    ? req.query.statut
    : 'en_attente'
  try {
    const demandes = await listerDemandesAchat(statut)
    res.json({ demandes })
  } catch (err) {
    repondreErreur(res, err)
  }
})

// POST /api/achats/demandes/:id/valider
router.post('/demandes/:id/valider', autoriser('paiements.gerer'), async (req, res) => {
  const id = idValide(req.params.id)
  if (!id) return res.status(400).json({ message: 'Identifiant invalide.' })

  try {
    const resultat = await validerDemandeAchat(id, req.utilisateur.id)
    res.json(resultat)
  } catch (err) {
    repondreErreur(res, err)
  }
})

// POST /api/achats/demandes/:id/rejeter  { motif }
router.post('/demandes/:id/rejeter', autoriser('paiements.gerer'), async (req, res) => {
  const id = idValide(req.params.id)
  if (!id) return res.status(400).json({ message: 'Identifiant invalide.' })

  const motif = typeof req.body?.motif === 'string' ? req.body.motif.trim() : ''
  if (!motif) return res.status(400).json({ message: 'Un motif de rejet est requis.' })

  try {
    const resultat = await rejeterDemandeAchat(id, req.utilisateur.id, motif)
    res.json(resultat)
  } catch (err) {
    repondreErreur(res, err)
  }
})

export default router