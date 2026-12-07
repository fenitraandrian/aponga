ALTER TABLE notification ADD COLUMN IF NOT EXISTS auteur VARCHAR(150);

CREATE OR REPLACE FUNCTION notifier_validation_depot() RETURNS trigger AS $$
DECLARE
  destinataire INTEGER;
  titre_exercice TEXT;
  nom_auteur TEXT;
BEGIN
  IF NEW.statut IS DISTINCT FROM OLD.statut AND NEW.statut IN ('valide', 'rejete') THEN
    SELECT m.id_utilisateur INTO destinataire FROM membre m WHERE m.id = NEW.id_membre;
    SELECT c.titre INTO titre_exercice FROM consigne c WHERE c.id = NEW.id_consigne;
    SELECT u.prenom || ' ' || u.nom INTO nom_auteur FROM utilisateur u WHERE u.id = NEW.valide_par;

    INSERT INTO notification (id_utilisateur, type, message, lien, auteur)
    VALUES (
      destinataire,
      'validation_depot',
      CASE
        WHEN NEW.statut = 'valide'
          THEN 'a validé votre exercice « ' || titre_exercice || ' ». Note : ' || NEW.note || '/20.'
        ELSE 'a demandé une correction de votre exercice « ' || titre_exercice || ' ». Consultez le commentaire.'
      END,
      '/mes-exercices',
      nom_auteur
    );
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;