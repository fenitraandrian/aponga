CREATE TABLE IF NOT EXISTS parametre (
  cle VARCHAR(100) PRIMARY KEY,
  valeur TEXT NOT NULL,
  type VARCHAR(20) NOT NULL CHECK (type IN ('entier', 'texte')),
  libelle VARCHAR(200) NOT NULL,
  modifie_le TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

INSERT INTO parametre (cle, valeur, type, libelle) VALUES
  ('journal_conservation_mois', '24', 'entier', 'Durée de conservation du journal (mois)'),
  ('desinscription_delai_heures', '24', 'entier', 'Délai de désinscription avant la séance (heures)'),
  ('ecole_nom', 'APONGA', 'texte', 'Nom de l''école'),
  ('ecole_contact', '', 'texte', 'Adresse de contact (e-mail)')
ON CONFLICT (cle) DO NOTHING;