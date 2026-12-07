INSERT INTO permission (code, description)
SELECT 'parametres.gerer', 'Modifier les paramètres généraux de l''école'
WHERE NOT EXISTS (SELECT 1 FROM permission WHERE code = 'parametres.gerer');

INSERT INTO role_permission (id_role, id_permission)
SELECT r.id, p.id
FROM role r, permission p
WHERE r.code = 'administrateur'
  AND p.code = 'parametres.gerer'
  AND NOT EXISTS (
    SELECT 1 FROM role_permission rp WHERE rp.id_role = r.id AND rp.id_permission = p.id
  );

  DELETE FROM parametre WHERE cle = 'abonnement_rappel_jours';