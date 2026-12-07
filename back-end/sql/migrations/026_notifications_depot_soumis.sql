CREATE OR REPLACE FUNCTION notifier_depot_soumis() RETURNS trigger AS $$
DECLARE
  id_user_enseignant INTEGER;
  titre_exercice TEXT;
  nom_apprenant TEXT;
BEGIN
  SELECT m.id_utilisateur, c.titre
    INTO id_user_enseignant, titre_exercice
    FROM consigne c
    JOIN seance s ON s.id = c.id_seance
    JOIN membre m ON m.id = s.id_enseignant
   WHERE c.id = NEW.id_consigne;

  SELECT u.prenom || ' ' || u.nom
    INTO nom_apprenant
    FROM membre m
    JOIN utilisateur u ON u.id = m.id_utilisateur
   WHERE m.id = NEW.id_membre;

  IF id_user_enseignant IS NOT NULL THEN
    INSERT INTO notification (id_utilisateur, type, message, lien, auteur)
    VALUES (
      id_user_enseignant,
      'depot_a_valider',
      'a déposé l''exercice « ' || titre_exercice || ' » (version ' || NEW.numero_version || ').',
      '/exercices/a-valider',
      nom_apprenant
    );
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_notifier_depot_soumis ON depot;
CREATE TRIGGER trg_notifier_depot_soumis
AFTER INSERT ON depot
FOR EACH ROW EXECUTE FUNCTION notifier_depot_soumis();