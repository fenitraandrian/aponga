BEGIN;

-- Prix d'un cours (formation uniquement, en Ariary entiers)
ALTER TABLE etude ADD COLUMN IF NOT EXISTS prix INTEGER NULL;
ALTER TABLE etude DROP CONSTRAINT IF EXISTS chk_etude_prix;
ALTER TABLE etude ADD CONSTRAINT chk_etude_prix
  CHECK (prix IS NULL OR (prix >= 0 AND type_etude = 'formation'));

-- Demandes d'achat envoyées par l'apprenant
CREATE TABLE IF NOT EXISTS demande_achat_cours (
  id SERIAL PRIMARY KEY,
  id_membre INTEGER NOT NULL REFERENCES membre(id) ON DELETE RESTRICT,
  id_formation INTEGER NOT NULL REFERENCES etude(id) ON DELETE RESTRICT,
  montant INTEGER NOT NULL CHECK (montant > 0),
  reference_transfert VARCHAR(100) NOT NULL,
  statut VARCHAR(20) NOT NULL DEFAULT 'en_attente'
    CHECK (statut IN ('en_attente', 'validee', 'rejetee')),
  motif_rejet TEXT NULL,
  cree_le TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  traite_par INTEGER NULL REFERENCES utilisateur(id) ON DELETE SET NULL,
  traite_le TIMESTAMPTZ NULL
);

-- Une seule demande en attente par apprenant et par cours
CREATE UNIQUE INDEX IF NOT EXISTS uniq_demande_achat_en_attente
  ON demande_achat_cours (id_membre, id_formation)
  WHERE statut = 'en_attente';

-- Accès accordé une fois la demande validée
CREATE TABLE IF NOT EXISTS acces_cours (
  id SERIAL PRIMARY KEY,
  id_membre INTEGER NOT NULL REFERENCES membre(id) ON DELETE RESTRICT,
  id_formation INTEGER NOT NULL REFERENCES etude(id) ON DELETE RESTRICT,
  id_demande INTEGER NOT NULL REFERENCES demande_achat_cours(id) ON DELETE RESTRICT,
  accorde_le TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (id_membre, id_formation)
);

COMMIT; 