import 'dotenv/config'
import nodemailer from 'nodemailer'
import { pool } from '../db.js'
import path from 'node:path'



const transporteur = nodemailer.createTransport({
  host: process.env.SMTP_HOST,
  port: Number(process.env.SMTP_PORT ?? 2525),
  auth: { user: process.env.SMTP_USER, pass: process.env.SMTP_PASS },
})

// Mailtrap limite le débit : une pause entre deux envois
const PAUSE_MS = Number(process.env.EMAIL_PAUSE_MS ?? 10000)
let envoiEnCours = false
const LIEN_APP = process.env.FRONT_URL ?? 'http://localhost:5173'
const LOGO = path.resolve('assets/logo-aponga.png')

const pause = (ms) => new Promise((resolve) => setTimeout(resolve, ms))

// Empêche d'insérer du HTML depuis les noms ou les messages
function echapper(texte) {
  return String(texte ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
}

function corpsEmail({ prenom, auteur, message, lien }) {
  return `<!doctype html>
<html lang="fr">
<body style="margin:0;background:#f3f4f6;font-family:Arial,sans-serif;color:#081028;">
<table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="padding:24px 0;">
<tr><td align="center">
<table role="presentation" width="560" cellspacing="0" cellpadding="0" style="background:#ffffff;border-radius:10px;overflow:hidden;">
  <tr><td style="background:#081028;padding:20px;text-align:center;">
    <img src="cid:logo-aponga" alt="APONGA" width="120" style="display:block;margin:0 auto;">
  </td></tr>
  <tr><td style="padding:28px 32px;">
    <p style="margin:0 0 16px;">Bonjour ${prenom},</p>
    <p style="margin:0 0 24px;font-size:16px;line-height:1.5;">
      <strong>${auteur}</strong> ${message}
    </p>
    <a href="${lien}" style="display:inline-block;background:#081028;color:#ffffff;text-decoration:none;padding:12px 22px;border-radius:8px;font-weight:bold;">
      Ouvrir APONGA
    </a>
  </td></tr>
  <tr><td style="padding:16px 32px;background:#f9fafb;font-size:12px;color:#6b7280;">
    Vous recevez cet e-mail parce que vous avez un compte APONGA.
  </td></tr>
</table>
</td></tr>
</table>
</body>
</html>`
}

export async function envoyerEmailsEnAttente() {
  if (envoiEnCours) return
  envoiEnCours = true

  try {
    const { rows } = await pool.query(
      `SELECT n.id, n.message, n.auteur,n.lien, u.email, u.prenom
         FROM notification n
         JOIN utilisateur u ON u.id = n.id_utilisateur
        WHERE n.email_envoye = FALSE
        ORDER BY n.id
        LIMIT 20`
    )

    for (const n of rows) {
      try {
        await transporteur.sendMail({
          from: process.env.SMTP_FROM,
          to: n.email,
          subject: `APONGA : ${n.auteur ?? 'nouvelle notification'}`,
          text: `Bonjour ${n.prenom},\n\n${n.auteur ?? 'APONGA'} ${n.message}\n\nOuvrir APONGA : ${LIEN_APP}${n.lien ?? ''}`,
          html: corpsEmail({
            prenom: echapper(n.prenom),
            auteur: echapper(n.auteur ?? 'APONGA'),
            message: echapper(n.message),
            lien: `${LIEN_APP}${n.lien ?? ''}`,
          }),
          attachments: [{ filename: 'logo-aponga.png', path: LOGO, cid: 'logo-aponga' }],
        })
        await pool.query('UPDATE notification SET email_envoye = TRUE WHERE id = $1', [n.id])
        await pause(PAUSE_MS)
      } catch (err) {
        console.error(`E-mail non envoyé (notification ${n.id}) :`, err.message)
        // Limite de débit atteinte : on arrête le lot, le reste partira au passage suivant
        if (String(err.message).includes('550')) break
      }
    }
  } finally {
    envoiEnCours = false
  }
}

// Vérifie toutes les 60 secondes
export function demarrerEnvoiEmails() {
  setInterval(() => {
    envoyerEmailsEnAttente().catch((err) => console.error(err))
  }, 60_000)
}