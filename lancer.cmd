cd D:\STUDY\S6\stage-L3\projet-aponga\aponga_from_scratch\aponga_vue>npm run dev 

cd D:\STUDY\S6\stage-L3\projet-aponga\aponga_from_scratch\back-end>npm run dev

@REM  Si tu utilises Docker pour le front, lance 
docker compose up dev

docker compose down
@REM  (une nouvelle dépendance demande toujours --build) :
docker compose up --build

@REM  rehefa manova front
docker compose restart dev

@REM  rehefa manova back ()
docker compose restart back 

@REM  pour acceder a la base sur docker
docker exec -it aponga_from_scratch-db-1 psql -U postgres -d aponga  

@REM  pour demarrer un conteneur non-demarre:
docker compose up -d <nom_conteneur>
docker compose up -d back

@REM  pour executer une requette dans docker >>powershell
Get-Content back-end\sql\migrations\031_achat_cours.sql | docker compose exec -T db psql -U postgres -d aponga

@REM  pour appliquer le lancement d'un script avec l'encoding 
$OutputEncoding = [System.Text.Encoding]::UTF8
Get-Content -Encoding utf8 back-end/sql/migrations/031_achat_cours.sql | docker compose exec -T db psql -U postgres -d aponga
Get-Content -Encoding utf8 back-end/sql/migrations/028_quiz.sql | docker compose exec -T db psql -U postgres -d aponga

@REM  commande pour purger quelques lignes (SQL)
@REM  Vieillis quelques entrées :
UPDATE journal_activite SET cree_le = NOW() - INTERVAL '3 months' WHERE id IN (SELECT id FROM journal_activite LIMIT 5);

@REM  Mets la durée à 1 mois : 
UPDATE parametre SET valeur = '1' WHERE cle = 'journal_conservation_mois';

@REM pour rechercher le fichier qui contient ce mot 
Get-ChildItem back-end/src -Recurse -Filter *.js | Select-String "INSERT INTO membre"