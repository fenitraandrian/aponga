-- ============================================================================
-- SCHEMA APONGA : PostgreSQL 14/15 (partie 1 : identité et accès)
-- ============================================================================

-- Fonction partagée : met à jour updated_at à chaque UPDATE
-- (remplace « ON UPDATE CURRENT_TIMESTAMP » de MySQL)
CREATE OR REPLACE FUNCTION maj_updated_at() RETURNS TRIGGER AS $$
BEGIN
   NEW.updated_at = CURRENT_TIMESTAMP;
   RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Profil du tenant : UNE seule ligne (l'instance EST l'organisation)
CREATE TABLE organisation (
   id SMALLINT PRIMARY KEY DEFAULT 1,
   nom VARCHAR(150) NOT NULL,
   type VARCHAR(50),
   statut VARCHAR(20) NOT NULL DEFAULT 'active',
   created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   CONSTRAINT chk_organisation_unique CHECK (id = 1),
   CONSTRAINT chk_organisation_statut CHECK (statut IN ('active','suspendue','archivee'))
);
CREATE TRIGGER trg_organisation_updated_at
BEFORE UPDATE ON organisation
FOR EACH ROW EXECUTE FUNCTION maj_updated_at();

CREATE TABLE utilisateur (
   id SERIAL PRIMARY KEY,
   nom VARCHAR(100) NOT NULL,
   prenom VARCHAR(100) NOT NULL,
   email VARCHAR(150) UNIQUE,
   telephone VARCHAR(30) UNIQUE,
   -- Nullable : connexion par téléphone/OTP/SSO possible plus tard
   mot_de_passe_hash VARCHAR(255) NULL,
   date_naissance DATE,
   statut VARCHAR(20) NOT NULL DEFAULT 'actif',
   created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   CONSTRAINT chk_utilisateur_statut CHECK (statut IN ('actif','suspendu','anonymise')),
   -- 'anonymise' = droit à l'effacement (RGPD) : on efface l'identité, pas les faits
   CONSTRAINT chk_utilisateur_contact CHECK (email IS NOT NULL OR telephone IS NOT NULL OR statut = 'anonymise')
);
CREATE TRIGGER trg_utilisateur_updated_at
BEFORE UPDATE ON utilisateur
FOR EACH ROW EXECUTE FUNCTION maj_updated_at();

-- Sessions : une ligne par connexion active. Déconnexion = remplir revoquee_le.
CREATE TABLE session_utilisateur (
   id SERIAL PRIMARY KEY,
   id_utilisateur INT NOT NULL,
   empreinte_jeton CHAR(64) NOT NULL UNIQUE,
   adresse_ip VARCHAR(45) NULL,
   agent_utilisateur VARCHAR(255) NULL,
   cree_le TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
   expire_le TIMESTAMP NOT NULL,
   revoquee_le TIMESTAMP NULL,
   CONSTRAINT chk_session_expiration CHECK (expire_le > cree_le),
   FOREIGN KEY (id_utilisateur) REFERENCES utilisateur(id) ON DELETE CASCADE
);
CREATE INDEX idx_session_utilisateur ON session_utilisateur(id_utilisateur);

-- Mot de passe oublié : jeton à usage unique, de courte durée
CREATE TABLE reinitialisation_mot_de_passe (
   id SERIAL PRIMARY KEY,
   id_utilisateur INT NOT NULL,
   empreinte_jeton CHAR(64) NOT NULL UNIQUE,
   cree_le TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
   expire_le TIMESTAMP NOT NULL,
   utilisee_le TIMESTAMP NULL,
   CONSTRAINT chk_reinit_expiration CHECK (expire_le > cree_le),
   FOREIGN KEY (id_utilisateur) REFERENCES utilisateur(id) ON DELETE CASCADE
);
CREATE INDEX idx_reinit_utilisateur ON reinitialisation_mot_de_passe(id_utilisateur);

-- [C2] Adhésion au tenant : c'est le membre que connaissent tous les autres blocs
CREATE TABLE membre (
   id SERIAL PRIMARY KEY,
   id_utilisateur INT NOT NULL UNIQUE,
   statut VARCHAR(20) NOT NULL DEFAULT 'actif',
   created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   CONSTRAINT chk_membre_statut CHECK (statut IN ('actif','suspendu','inactif','archive')),
   FOREIGN KEY (id_utilisateur) REFERENCES utilisateur(id) ON DELETE RESTRICT
);

CREATE TABLE statut_membre_historique (
   id SERIAL PRIMARY KEY,
   id_membre INT NOT NULL,
   ancien_statut VARCHAR(20),
   nouveau_statut VARCHAR(20) NOT NULL,
   date_changement TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   modifie_par INT NULL,
   raison TEXT,
   FOREIGN KEY (id_membre) REFERENCES membre(id) ON DELETE RESTRICT,
   FOREIGN KEY (modifie_par) REFERENCES membre(id) ON DELETE RESTRICT
);

CREATE TABLE role (
   id SERIAL PRIMARY KEY,
   code VARCHAR(50) NOT NULL UNIQUE,
   nom VARCHAR(100) NOT NULL
);

CREATE TABLE permission (
   id SERIAL PRIMARY KEY,
   code VARCHAR(60) NOT NULL UNIQUE,
   description VARCHAR(255)
);

CREATE TABLE role_permission (
   id_role INT NOT NULL,
   id_permission INT NOT NULL,
   PRIMARY KEY (id_role, id_permission),
   FOREIGN KEY (id_role) REFERENCES role(id) ON DELETE CASCADE,
   FOREIGN KEY (id_permission) REFERENCES permission(id) ON DELETE CASCADE
);

CREATE TABLE membre_role (
   id SERIAL PRIMARY KEY,
   id_membre INT NOT NULL,
   id_role INT NOT NULL,
   attribue_par INT NULL,
   created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   FOREIGN KEY (id_membre) REFERENCES membre(id) ON DELETE RESTRICT,
   FOREIGN KEY (id_role) REFERENCES role(id) ON DELETE RESTRICT,
   FOREIGN KEY (attribue_par) REFERENCES membre(id) ON DELETE RESTRICT,
   UNIQUE (id_membre, id_role)
);

-- Tutelle / supervision : entre deux MEMBRES
--  parent, tuteur_legal : tutelle d'un mineur (consentement possible)
--  responsable_groupe   : le responsable d'un groupe suit la progression de ses membres
--  delegue              : délégation de lecture
CREATE TABLE tutelle (
   id SERIAL PRIMARY KEY,
   id_tuteur INT NOT NULL,
   id_apprenant INT NOT NULL,
   type_relation VARCHAR(30) NOT NULL,
   consentement_requis BOOLEAN NOT NULL DEFAULT FALSE,
   consentement_donne_le TIMESTAMP NULL,
   statut VARCHAR(20) NOT NULL DEFAULT 'active',
   revoquee_le TIMESTAMP NULL,
   revoquee_par INT NULL,
   motif_revocation TEXT NULL,
   created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   CONSTRAINT chk_tutelle_type CHECK (type_relation IN ('parent','tuteur_legal','responsable_groupe','delegue')),
   CONSTRAINT chk_tutelle_statut CHECK (statut IN ('active','revoquee')),
   CONSTRAINT chk_tutelle_distincts CHECK (id_tuteur <> id_apprenant),
   FOREIGN KEY (id_tuteur) REFERENCES membre(id) ON DELETE RESTRICT,
   FOREIGN KEY (id_apprenant) REFERENCES membre(id) ON DELETE RESTRICT,
   FOREIGN KEY (revoquee_par) REFERENCES membre(id) ON DELETE RESTRICT,
   UNIQUE (id_tuteur, id_apprenant, type_relation)
);
CREATE TRIGGER trg_tutelle_updated_at
BEFORE UPDATE ON tutelle
FOR EACH ROW EXECUTE FUNCTION maj_updated_at();

-- Groupe : regroupement de membres, support de la licence de groupe.
-- Ce n'est PAS une organisation (le tenant est l'instance).
CREATE TABLE groupe (
   id SERIAL PRIMARY KEY,
   nom VARCHAR(150) NOT NULL UNIQUE,
   description TEXT,
   id_responsable INT NOT NULL,
   statut VARCHAR(20) NOT NULL DEFAULT 'actif',
   created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   CONSTRAINT chk_groupe_statut CHECK (statut IN ('actif','archive')),
   FOREIGN KEY (id_responsable) REFERENCES membre(id) ON DELETE RESTRICT
);

CREATE TABLE groupe_membre (
   id SERIAL PRIMARY KEY,
   id_groupe INT NOT NULL,
   id_membre INT NOT NULL,
   created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
   FOREIGN KEY (id_groupe) REFERENCES groupe(id) ON DELETE RESTRICT,
   FOREIGN KEY (id_membre) REFERENCES membre(id) ON DELETE RESTRICT,
   UNIQUE (id_groupe, id_membre)
);

-- Paramètres de la plateforme (configuration, valable pour tout le tenant)
CREATE TABLE parametre (
   cle VARCHAR(60) PRIMARY KEY,
   valeur VARCHAR(255) NOT NULL,
   description VARCHAR(255)
);

-- =========================================================
-- Couche pédagogique : formations, unités, cours, ressources
-- =========================================================

-- Niveaux (débutant, intermédiaire, ...)
CREATE TABLE niveau (
  id SERIAL PRIMARY KEY,
  nom VARCHAR(100) NOT NULL UNIQUE,
  ordre INT NOT NULL UNIQUE,
  cree_le TIMESTAMP NOT NULL DEFAULT NOW()          -- RENOMMAGE (created_at)
);

CREATE TABLE categorie (
  id SERIAL PRIMARY KEY,
  nom VARCHAR(100) NOT NULL UNIQUE,
  description TEXT
);

-- Point d'extension : un nouveau type d'activité = une ligne ici
CREATE TABLE type_activite (
  code VARCHAR(50) PRIMARY KEY,
  libelle VARCHAR(150) NOT NULL
);

CREATE TABLE competence (
  id SERIAL PRIMARY KEY,
  id_categorie INT REFERENCES categorie(id) ON DELETE RESTRICT,
  id_niveau INT REFERENCES niveau(id) ON DELETE RESTRICT,
  libelle VARCHAR(150) NOT NULL,
  description TEXT,
  cree_le TIMESTAMP NOT NULL DEFAULT NOW()          -- RENOMMAGE
);

-- Identité stable : formation (sans parent) ou unité d'apprentissage (avec parent)
CREATE TABLE etude (
  id SERIAL PRIMARY KEY,
  type_etude VARCHAR(20) NOT NULL                   -- AJOUT
    CHECK (type_etude IN ('formation', 'unite')),
  id_parent INT REFERENCES etude(id) ON DELETE RESTRICT,
  id_categorie INT REFERENCES categorie(id) ON DELETE RESTRICT,
  id_niveau INT REFERENCES niveau(id) ON DELETE RESTRICT,
  id_niveau_prerequis INT REFERENCES niveau(id) ON DELETE RESTRICT,
  ordre INT NOT NULL DEFAULT 0,                     -- AJOUT : ordre des unités dans une formation
  titre VARCHAR(200) NOT NULL,
  cree_le TIMESTAMP NOT NULL DEFAULT NOW(),         -- RENOMMAGE
  modifie_le TIMESTAMP NOT NULL DEFAULT NOW(),      -- RENOMMAGE
  CONSTRAINT chk_etude_hierarchie CHECK (           -- AJOUT
    (type_etude = 'formation' AND id_parent IS NULL)
    OR (type_etude = 'unite' AND id_parent IS NOT NULL)
  )
);

-- Instantané d'une étude. Une fois publié, son contenu ne change plus.
CREATE TABLE version_etude (
  id SERIAL PRIMARY KEY,
  id_etude INT NOT NULL REFERENCES etude(id) ON DELETE RESTRICT,
  numero INT NOT NULL,
  etat VARCHAR(20) NOT NULL DEFAULT 'brouillon'
    CHECK (etat IN ('brouillon', 'publiee', 'depreciee', 'archivee')),
  titre VARCHAR(200) NOT NULL,
  description TEXT,
  -- Référence vers la règle d'évaluation : la clé étrangère sera ajoutée
  -- avec la couche politique, plus tard
  id_version_politique INT NULL,
  publie_le TIMESTAMP NULL,
  publie_par INT NULL REFERENCES membre(id) ON DELETE RESTRICT,
  cree_le TIMESTAMP NOT NULL DEFAULT NOW(),         -- RENOMMAGE
  UNIQUE (id_etude, numero)
);

-- Un cours (activité) rattaché à une unité
CREATE TABLE definition_activite (
  id SERIAL PRIMARY KEY,
  id_etude INT NOT NULL REFERENCES etude(id) ON DELETE RESTRICT,
  code_type_activite VARCHAR(50) NOT NULL           -- RENOMMAGE (type)
    REFERENCES type_activite(code) ON DELETE RESTRICT,
  titre VARCHAR(200),
  description TEXT,
  cree_le TIMESTAMP NOT NULL DEFAULT NOW()          -- RENOMMAGE
);

CREATE TABLE version_activite (
  id SERIAL PRIMARY KEY,
  id_definition_activite INT NOT NULL REFERENCES definition_activite(id) ON DELETE RESTRICT,
  numero INT NOT NULL,
  etat VARCHAR(20) NOT NULL DEFAULT 'brouillon'
    CHECK (etat IN ('brouillon', 'publiee', 'depreciee', 'archivee')),
  titre_version VARCHAR(200),
  description TEXT,
  duree_estimee_min INT NULL,
  publie_le TIMESTAMP NULL,
  publie_par INT NULL REFERENCES membre(id) ON DELETE RESTRICT,  -- AJOUT
  cree_le TIMESTAMP NOT NULL DEFAULT NOW(),         -- RENOMMAGE
  UNIQUE (id_definition_activite, numero)
);

-- Composition : quelles versions d'activités forment une version d'étude
CREATE TABLE version_etude_activite (
  id_version_etude INT NOT NULL REFERENCES version_etude(id) ON DELETE RESTRICT,
  id_version_activite INT NOT NULL REFERENCES version_activite(id) ON DELETE RESTRICT,
  ordre INT NOT NULL DEFAULT 0,
  obligatoire BOOLEAN NOT NULL DEFAULT TRUE,        -- RENOMMAGE de TINYINT(1)
  PRIMARY KEY (id_version_etude, id_version_activite)
);

-- Compétences validées par la réussite d'une version d'étude
CREATE TABLE version_etude_competence (
  id_version_etude INT NOT NULL REFERENCES version_etude(id) ON DELETE RESTRICT,
  id_competence INT NOT NULL REFERENCES competence(id) ON DELETE RESTRICT,
  PRIMARY KEY (id_version_etude, id_competence)
);

-- Compétences travaillées par une version d'activité
CREATE TABLE activite_competence (
  id_version_activite INT NOT NULL REFERENCES version_activite(id) ON DELETE RESTRICT,
  id_competence INT NOT NULL REFERENCES competence(id) ON DELETE RESTRICT,
  PRIMARY KEY (id_version_activite, id_competence)
);

-- Médias rattachés à une version d'activité
CREATE TABLE ressource (
  id SERIAL PRIMARY KEY,
  id_version_activite INT NOT NULL REFERENCES version_activite(id) ON DELETE RESTRICT,
  type_media VARCHAR(30) NOT NULL
    CHECK (type_media IN ('video', 'pdf', 'audio', 'image', 'lien')),
  titre VARCHAR(200),
  url TEXT NOT NULL,
  duree_secondes INT NULL,
  ordre INT NOT NULL DEFAULT 0,
  cree_le TIMESTAMP NOT NULL DEFAULT NOW()          -- RENOMMAGE
);

-- =========================================================
-- Fonctions et triggers
-- =========================================================

-- Met à jour modifie_le à chaque modification d'une étude
CREATE OR REPLACE FUNCTION maj_modifie_le()        -- AJOUT
RETURNS TRIGGER AS $$
BEGIN
  NEW.modifie_le = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_etude_modifie_le
BEFORE UPDATE ON etude
FOR EACH ROW EXECUTE FUNCTION maj_modifie_le();

-- Une version publiée est immuable : seul l'etat peut changer (ex. vers 'depreciee')
CREATE OR REPLACE FUNCTION bloquer_version_publiee()   -- AJOUT
RETURNS TRIGGER AS $$
BEGIN
  IF OLD.etat = 'publiee'
     AND (to_jsonb(NEW) - 'etat') <> (to_jsonb(OLD) - 'etat') THEN
    RAISE EXCEPTION 'Une version publiée est immuable : créez une nouvelle version.';
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_version_etude_immuable
BEFORE UPDATE ON version_etude
FOR EACH ROW EXECUTE FUNCTION bloquer_version_publiee();

CREATE TRIGGER trg_version_activite_immuable
BEFORE UPDATE ON version_activite
FOR EACH ROW EXECUTE FUNCTION bloquer_version_publiee();

-- Description présentée de la formation ou de l'unité
ALTER TABLE etude ADD COLUMN description TEXT;

-- nanisy an'ito satria hoe misy an le parcpours normal et particulier teo @ resaka niveau 
-- MODIFICATION : début
ALTER TABLE etude ADD COLUMN parcours_particulier BOOLEAN NOT NULL DEFAULT FALSE;

-- Une formation n'a pas de niveau
ALTER TABLE etude ADD CONSTRAINT chk_etude_niveau_unite CHECK (
  type_etude = 'unite'
  OR (id_niveau IS NULL AND id_niveau_prerequis IS NULL AND parcours_particulier = FALSE)
);

-- Un prérequis choisi à la main n'existe que pour un parcours particulier
ALTER TABLE etude ADD CONSTRAINT chk_etude_prerequis_particulier CHECK (
  parcours_particulier OR id_niveau_prerequis IS NULL
);
-- MODIFICATION : fin

-- Historique des niveaux suivis par un membre.
-- Une affectation est active tant que date_fin est vide.
CREATE TABLE affectation_niveau (
  id          SERIAL PRIMARY KEY,
  id_membre   INTEGER NOT NULL REFERENCES membre(id) ON DELETE RESTRICT,
  id_niveau   INTEGER NOT NULL REFERENCES niveau(id) ON DELETE RESTRICT,
  date_debut  DATE NOT NULL DEFAULT CURRENT_DATE,
  date_fin    DATE,
  cree_le     TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT chk_affectation_dates CHECK (date_fin IS NULL OR date_fin >= date_debut)
);

-- Un membre n'a qu'une seule affectation active à la fois
CREATE UNIQUE INDEX uq_affectation_active
  ON affectation_niveau (id_membre)
  WHERE date_fin IS NULL;

-- Pour l'historique par niveau (T16)
CREATE INDEX idx_affectation_niveau_niveau ON affectation_niveau (id_niveau);

CREATE TABLE seance (
  id             SERIAL PRIMARY KEY,
  id_etude       INTEGER NOT NULL REFERENCES etude(id) ON DELETE RESTRICT,
  id_enseignant  INTEGER NOT NULL REFERENCES membre(id) ON DELETE RESTRICT,
  date_debut     TIMESTAMPTZ NOT NULL,
  duree_minutes  INTEGER NOT NULL CHECK (duree_minutes > 0 AND duree_minutes <= 1440),
  cree_le        TIMESTAMP NOT NULL DEFAULT NOW()
);

-- Pour le planning d'un enseignant et le contrôle des chevauchements
CREATE INDEX idx_seance_enseignant_date ON seance (id_enseignant, date_debut);
CREATE INDEX idx_seance_etude ON seance (id_etude);

-- Conteneur de contenu : un ensemble de fichiers rattaché à une unité, et optionnellement à une séance
CREATE TABLE conteneur_contenu (
  id          SERIAL PRIMARY KEY,
  id_etude    INTEGER NOT NULL REFERENCES etude(id) ON DELETE RESTRICT,
  id_seance   INTEGER REFERENCES seance(id) ON DELETE RESTRICT,
  titre       VARCHAR(200) NOT NULL,
  description TEXT,
  cree_par    INTEGER REFERENCES membre(id) ON DELETE RESTRICT,
  cree_le     TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_conteneur_etude ON conteneur_contenu (id_etude);
CREATE INDEX idx_conteneur_seance ON conteneur_contenu (id_seance);

-- Fichier téléversé : seul le nom aléatoire est utilisé sur le disque
CREATE TABLE fichier (
  id             SERIAL PRIMARY KEY,
  id_conteneur   INTEGER NOT NULL REFERENCES conteneur_contenu(id) ON DELETE CASCADE,
  nom_original   VARCHAR(255) NOT NULL,
  nom_stocke     VARCHAR(64) NOT NULL UNIQUE,
  type_mime      VARCHAR(100) NOT NULL,
  type_media     VARCHAR(20) NOT NULL CHECK (type_media IN ('pdf', 'image', 'audio', 'video')),
  taille_octets  BIGINT NOT NULL CHECK (taille_octets > 0),
  cree_le        TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_fichier_conteneur ON fichier (id_conteneur);

-- Affectation d'un enseignant à une unité. Active tant que date_fin est vide.
CREATE TABLE affectation_enseignant (
  id          SERIAL PRIMARY KEY,
  id_membre   INTEGER NOT NULL REFERENCES membre(id) ON DELETE RESTRICT,
  id_etude    INTEGER NOT NULL REFERENCES etude(id) ON DELETE RESTRICT,
  date_debut  DATE NOT NULL DEFAULT CURRENT_DATE,
  date_fin    DATE,
  cree_le     TIMESTAMP NOT NULL DEFAULT NOW(),
  CONSTRAINT chk_affectation_enseignant_dates CHECK (date_fin IS NULL OR date_fin >= date_debut)
);

-- Un enseignant n'est affecté qu'une fois à la fois à une même unité
CREATE UNIQUE INDEX uq_affectation_enseignant_active
  ON affectation_enseignant (id_membre, id_etude)
  WHERE date_fin IS NULL;

CREATE INDEX idx_affectation_enseignant_etude ON affectation_enseignant (id_etude);

-- Capacité optionnelle d'une séance (vide = pas de limite)
ALTER TABLE seance ADD COLUMN capacite INTEGER;
ALTER TABLE seance ADD CONSTRAINT chk_seance_capacite CHECK (capacite IS NULL OR capacite > 0);

-- Un apprenant inscrit à une séance. Une seule inscription par couple (séance, apprenant).
CREATE TABLE inscription_seance (
  id               SERIAL PRIMARY KEY,
  id_seance        INTEGER NOT NULL REFERENCES seance(id) ON DELETE CASCADE,
  id_membre        INTEGER NOT NULL REFERENCES membre(id) ON DELETE RESTRICT,
  inscrit_par      INTEGER NOT NULL REFERENCES membre(id) ON DELETE RESTRICT,
  date_inscription TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT uq_inscription_seance_membre UNIQUE (id_seance, id_membre)
);

CREATE INDEX idx_inscription_seance_membre ON inscription_seance (id_membre);

-- Solde de séances par apprenant et par niveau (rempli plus tard par le module paiement, T20)
CREATE TABLE solde_seance (
  id_membre INTEGER NOT NULL REFERENCES membre(id) ON DELETE RESTRICT,
  id_niveau INTEGER NOT NULL REFERENCES niveau(id) ON DELETE RESTRICT,
  nombre    INTEGER NOT NULL DEFAULT 0 CHECK (nombre >= 0),
  PRIMARY KEY (id_membre, id_niveau)
);

-- Niveau décompté lors de l'inscription (sert à rembourser le solde à la désinscription)
ALTER TABLE inscription_seance ADD COLUMN id_niveau INTEGER REFERENCES niveau(id) ON DELETE RESTRICT;

-- Présence d'un apprenant inscrit à une séance (présent ou absent)
CREATE TABLE presence_seance (
  id_seance     INTEGER NOT NULL,
  id_membre     INTEGER NOT NULL,
  present       BOOLEAN NOT NULL,
  marque_par    INTEGER NOT NULL REFERENCES membre(id) ON DELETE RESTRICT,
  date_marquage TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (id_seance, id_membre),
  CONSTRAINT fk_presence_inscription FOREIGN KEY (id_seance, id_membre)
    REFERENCES inscription_seance (id_seance, id_membre) ON DELETE CASCADE
);

CREATE TABLE regle_telechargement (
  type_fichier   VARCHAR(20) PRIMARY KEY
                 CHECK (type_fichier IN ('pdf', 'image', 'audio', 'video')),
  telechargeable BOOLEAN NOT NULL DEFAULT FALSE
);

-- Parcours d'essai gratuit : public, indépendant des unités de l'école

CREATE TABLE essai_parcours (
  code            VARCHAR(30) PRIMARY KEY,
  libelle         VARCHAR(100) NOT NULL,
  position_depart INTEGER NOT NULL CHECK (position_depart > 0)
);

CREATE TABLE essai_unite (
  id        SERIAL PRIMARY KEY,
  position  INTEGER NOT NULL UNIQUE CHECK (position > 0),
  titre     VARCHAR(200) NOT NULL,
  objectifs TEXT
);

CREATE TABLE essai_section (
  id        SERIAL PRIMARY KEY,
  id_unite  INTEGER NOT NULL REFERENCES essai_unite(id) ON DELETE CASCADE,
  position  INTEGER NOT NULL,
  titre     VARCHAR(200) NOT NULL,
  contenu   TEXT NOT NULL,
  CONSTRAINT uq_essai_section_position UNIQUE (id_unite, position)
);

CREATE TABLE essai_question (
  id        SERIAL PRIMARY KEY,
  id_unite  INTEGER NOT NULL REFERENCES essai_unite(id) ON DELETE CASCADE,
  position  INTEGER NOT NULL,
  enonce    TEXT NOT NULL,
  CONSTRAINT uq_essai_question_position UNIQUE (id_unite, position)
);

CREATE TABLE essai_choix (
  id           SERIAL PRIMARY KEY,
  id_question  INTEGER NOT NULL REFERENCES essai_question(id) ON DELETE CASCADE,
  position     INTEGER NOT NULL,
  texte        VARCHAR(300) NOT NULL,
  est_bonne    BOOLEAN NOT NULL DEFAULT FALSE,
  CONSTRAINT uq_essai_choix_position UNIQUE (id_question, position)
);

-- Une seule bonne réponse par question
CREATE UNIQUE INDEX uq_essai_choix_bonne ON essai_choix (id_question) WHERE est_bonne;

-- Exercices : consignes par séance, dépôts versionnés par apprenant, fichiers joints

CREATE TABLE consigne (
  id           SERIAL PRIMARY KEY,
  id_seance    INTEGER NOT NULL REFERENCES seance(id) ON DELETE CASCADE,
  titre        VARCHAR(200) NOT NULL,
  description  TEXT,
  date_limite  TIMESTAMPTZ,
  cree_le      TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE INDEX idx_consigne_seance ON consigne (id_seance);

CREATE TABLE depot (
  id              SERIAL PRIMARY KEY,
  id_consigne     INTEGER NOT NULL REFERENCES consigne(id) ON DELETE CASCADE,
  id_membre       INTEGER NOT NULL REFERENCES membre(id) ON DELETE RESTRICT,
  numero_version  INTEGER NOT NULL CHECK (numero_version > 0),
  statut          VARCHAR(20) NOT NULL DEFAULT 'soumis'
                  CHECK (statut IN ('soumis', 'valide', 'rejete')),
  depose_le       TIMESTAMP NOT NULL DEFAULT NOW(),
  note            NUMERIC(4,2) CHECK (note BETWEEN 0 AND 20),
  commentaire     TEXT,
  valide_par      INTEGER REFERENCES membre(id) ON DELETE RESTRICT,
  valide_le       TIMESTAMP,
  CONSTRAINT uq_depot_version UNIQUE (id_consigne, id_membre, numero_version),
  CONSTRAINT ck_depot_validation CHECK (statut = 'soumis' OR valide_le IS NOT NULL)
);
CREATE INDEX idx_depot_membre ON depot (id_membre);
CREATE INDEX idx_depot_statut ON depot (statut);

CREATE TABLE depot_fichier (
  id            SERIAL PRIMARY KEY,
  id_depot      INTEGER NOT NULL REFERENCES depot(id) ON DELETE CASCADE,
  nom_original  VARCHAR(255) NOT NULL,
  chemin        VARCHAR(500) NOT NULL,
  type_mime     VARCHAR(100) NOT NULL,
  taille        INTEGER NOT NULL CHECK (taille > 0)
);
CREATE INDEX idx_depot_fichier_depot ON depot_fichier (id_depot);

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'uq_solde_membre_niveau') THEN
    ALTER TABLE solde_seance
      ADD CONSTRAINT uq_solde_membre_niveau UNIQUE (id_membre, id_niveau);
  END IF;
END $$;

-- Journal d'activité : une ligne par action d'écriture réussie
CREATE TABLE journal_activite (
  id              SERIAL PRIMARY KEY,
  cree_le         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  id_utilisateur  INTEGER REFERENCES utilisateur(id) ON DELETE SET NULL,
  methode         VARCHAR(10) NOT NULL,
  route           VARCHAR(255) NOT NULL,
  entite          VARCHAR(60) NOT NULL,
  statut          INTEGER NOT NULL,
  details         JSONB,
  adresse_ip      VARCHAR(45)
);

CREATE INDEX idx_journal_date ON journal_activite (cree_le DESC);
CREATE INDEX idx_journal_utilisateur ON journal_activite (id_utilisateur);
CREATE INDEX idx_journal_entite ON journal_activite (entite);

CREATE TABLE IF NOT EXISTS tarif_niveau (
  id_niveau INTEGER PRIMARY KEY REFERENCES niveau(id) ON DELETE CASCADE,
  prix_seance NUMERIC(12,2) NOT NULL CHECK (prix_seance > 0)
);

-- Paiements enregistrés
CREATE TABLE IF NOT EXISTS paiement (
  id SERIAL PRIMARY KEY,
  id_membre INTEGER NOT NULL REFERENCES membre(id) ON DELETE CASCADE,
  id_niveau INTEGER NOT NULL REFERENCES niveau(id),
  montant NUMERIC(12,2) NOT NULL CHECK (montant > 0),
  prix_seance NUMERIC(12,2) NOT NULL CHECK (prix_seance > 0),
  nombre_seances INTEGER NOT NULL CHECK (nombre_seances >= 0),
  reste_apres NUMERIC(12,2) NOT NULL CHECK (reste_apres >= 0),
  enregistre_par INTEGER REFERENCES utilisateur(id) ON DELETE SET NULL,
  cree_le TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS idx_paiement_membre ON paiement(id_membre);

-- Reste non utilisé, conservé par niveau
ALTER TABLE solde_seance
  ADD COLUMN IF NOT EXISTS reste NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (reste >= 0);

CREATE TABLE IF NOT EXISTS type_abonnement (
  id SERIAL PRIMARY KEY,
  libelle VARCHAR(100) NOT NULL UNIQUE,
  duree_jours INTEGER NOT NULL CHECK (duree_jours > 0),
  actif BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS abonnement (
  id SERIAL PRIMARY KEY,
  id_membre INTEGER NOT NULL REFERENCES membre(id) ON DELETE CASCADE,
  id_niveau INTEGER NOT NULL REFERENCES niveau(id),
  id_type INTEGER NOT NULL REFERENCES type_abonnement(id),
  id_paiement INTEGER REFERENCES paiement(id) ON DELETE SET NULL,
  date_debut DATE NOT NULL,
  date_fin DATE NOT NULL,
  CHECK (date_fin > date_debut)
);
CREATE INDEX IF NOT EXISTS idx_abonnement_membre_niveau
  ON abonnement(id_membre, id_niveau, date_fin);

ALTER TABLE paiement
  ADD COLUMN IF NOT EXISTS id_type_abonnement INTEGER REFERENCES type_abonnement(id);

INSERT INTO type_abonnement (libelle, duree_jours) VALUES
  ('Mensuel', 30),
  ('Trimestriel', 90)
ON CONFLICT (libelle) DO NOTHING;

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

ALTER TABLE notification
  ADD COLUMN IF NOT EXISTS email_envoye BOOLEAN NOT NULL DEFAULT FALSE;

-- Les notifications déjà existantes ne doivent pas partir par e-mail
UPDATE notification SET email_envoye = TRUE;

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