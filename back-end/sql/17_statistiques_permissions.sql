INSERT INTO permission (code, description)
SELECT 'statistiques.lire', 'Consulter les états et statistiques'
WHERE NOT EXISTS (SELECT 1 FROM permission WHERE code = 'statistiques.lire');

INSERT INTO role_permission (id_role, id_permission)
SELECT r.id, p.id
FROM role r, permission p
WHERE r.code = 'administrateur'
  AND p.code = 'statistiques.lire'
  AND NOT EXISTS (
    SELECT 1 FROM role_permission rp WHERE rp.id_role = r.id AND rp.id_permission = p.id
  );