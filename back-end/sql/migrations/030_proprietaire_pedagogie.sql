BEGIN;

ALTER TABLE etude ADD COLUMN IF NOT EXISTS cree_par INTEGER REFERENCES membre(id) ON DELETE SET NULL;

-- Toutes les formations et unités existantes sont attribuées au formateur choisi.
-- Remplace 5 par l'id_membre du formateur (voir la requête de liste des formateurs).
UPDATE etude SET cree_par = 5 WHERE cree_par IS NULL;

COMMIT;