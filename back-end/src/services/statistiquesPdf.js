import PDFDocument from 'pdfkit';

const TITRES = {
  effectifs: 'Effectifs par niveau',
  seances: 'Inscrits par séance',
  finances: 'Encaissements par mois',
};

const MARGE = 50;
const FUSEAU = 'Indian/Antananarivo';

// MODIFICATION : début (formatage des valeurs)
function formater(v) {
  if (v === null || v === undefined) return '';
  if (v instanceof Date) {
    return v.toLocaleString('fr-FR', {
      timeZone: FUSEAU,
      dateStyle: 'short',
      timeStyle: 'short',
    });
  }
  if (typeof v === 'number') return v.toLocaleString('fr-FR');
  return String(v);
}
// MODIFICATION : fin (formatage des valeurs)

// Génère le PDF d'un état et renvoie un Buffer.
// Les colonnes sont prises dans les clés de la première ligne, comme pour le CSV.
export function genererPdf({ etat, du, au, lignes }) {
  return new Promise((resolve, reject) => {
    const doc = new PDFDocument({ size: 'A4', margin: MARGE, bufferPages: true });
    const morceaux = [];
    doc.on('data', (m) => morceaux.push(m));
    doc.on('end', () => resolve(Buffer.concat(morceaux)));
    doc.on('error', reject);

    const largeur = doc.page.width - MARGE * 2;
    const cles = lignes.length ? Object.keys(lignes[0]) : [];
    const largeurColonne = cles.length ? largeur / cles.length : largeur;
    const largeurCellule = largeurColonne - 8;

    const dessinerEntete = () => {
      doc.font('Helvetica-Bold').fontSize(18).fillColor('#0b1530').text('APONGA', MARGE, MARGE);
      doc.font('Helvetica').fontSize(10).fillColor('#555')
        .text(`Période : du ${du} au ${au}`, MARGE)
        .text(`Généré le ${new Date().toLocaleDateString('fr-FR', { timeZone: FUSEAU })}`, MARGE);
      doc.moveDown(1);
      doc.font('Helvetica-Bold').fontSize(14).fillColor('#000').text(TITRES[etat] ?? etat, MARGE);
      doc.moveDown(0.5);
    };

    // MODIFICATION : début (lignes du tableau)
    const dessinerLigne = (valeurs, { entete = false } = {}) => {
      const textes = valeurs.map(formater);

      doc.font(entete ? 'Helvetica-Bold' : 'Helvetica').fontSize(10);
      const hauteur = Math.max(
        ...textes.map((t) => doc.heightOfString(t, { width: largeurCellule })),
      ) + 6;

      if (doc.y + hauteur > doc.page.height - MARGE) {
        doc.addPage();
        dessinerEntete();
      }

      const y = doc.y;
      if (entete) {
        doc.rect(MARGE, y, largeur, hauteur).fill('#eeeeee');
      }
      doc.fillColor('#000');
      textes.forEach((t, i) => {
        doc.text(t, MARGE + i * largeurColonne + 4, y + 3, {
          width: largeurCellule,
          align: typeof valeurs[i] === 'number' ? 'right' : 'left',
        });
      });
      doc.y = y + hauteur;
    };
    // MODIFICATION : fin (lignes du tableau)

    dessinerEntete();

    if (!lignes.length) {
      doc.font('Helvetica').fontSize(11).fillColor('#000').text('Aucune donnée pour cette période.', MARGE);
    } else {
      dessinerLigne(cles.map((c) => c.replace(/_/g, ' ')), { entete: true });
      for (const ligne of lignes) {
        dessinerLigne(cles.map((c) => ligne[c]));
      }
    }

    doc.end();
  });
}