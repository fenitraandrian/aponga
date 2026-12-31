BEGIN;

ALTER TABLE seance ADD COLUMN IF NOT EXISTS archivee_le TIMESTAMPTZ NULL;

ALTER TABLE inscription_seance DROP CONSTRAINT inscription_seance_id_seance_fkey;
ALTER TABLE inscription_seance ADD CONSTRAINT inscription_seance_id_seance_fkey
  FOREIGN KEY (id_seance) REFERENCES seance(id) ON DELETE RESTRICT;

ALTER TABLE consigne DROP CONSTRAINT consigne_id_seance_fkey;
ALTER TABLE consigne ADD CONSTRAINT consigne_id_seance_fkey
  FOREIGN KEY (id_seance) REFERENCES seance(id) ON DELETE RESTRICT;

ALTER TABLE quiz DROP CONSTRAINT quiz_id_seance_fkey;
ALTER TABLE quiz ADD CONSTRAINT quiz_id_seance_fkey
  FOREIGN KEY (id_seance) REFERENCES seance(id) ON DELETE RESTRICT;

COMMIT;