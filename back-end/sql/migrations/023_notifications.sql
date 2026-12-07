CREATE TABLE IF NOT EXISTS notification (
  id SERIAL PRIMARY KEY,
  id_utilisateur INTEGER NOT NULL REFERENCES utilisateur(id) ON DELETE CASCADE,
  type VARCHAR(50) NOT NULL,
  message TEXT NOT NULL,
  lien VARCHAR(255),
  lue BOOLEAN NOT NULL DEFAULT FALSE,
  cree_le TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_notification_utilisateur
  ON notification(id_utilisateur, lue);

CREATE OR REPLACE FUNCTION notifier_validation_depot() RETURNS trigger AS $$
DECLARE
  destinataire INTEGER;
  titre_exercice TEXT;
BEGIN
  IF NEW.statut IS DISTINCT FROM OLD.statut AND NEW.statut IN ('valide', 'rejete') THEN
    SELECT m.id_utilisateur INTO destinataire FROM membre m WHERE m.id = NEW.id_membre;
    SELECT c.titre INTO titre_exercice FROM consigne c WHERE c.id = NEW.id_consigne;

    INSERT INTO notification (id_utilisateur, type, message, lien)
    VALUES (
      destinataire,
      'validation_depot',
      CASE
        WHEN NEW.statut = 'valide'
          THEN 'Votre exercice « ' || titre_exercice || ' » a été validé (note : ' || NEW.note || '/20).'
        ELSE 'Votre exercice « ' || titre_exercice || ' » a été rejeté. Consultez le commentaire.'
      END,
      '/mes-exercices'
    );
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_notifier_validation_depot ON depot;
CREATE TRIGGER trg_notifier_validation_depot
AFTER UPDATE ON depot
FOR EACH ROW EXECUTE FUNCTION notifier_validation_depot();