CREATE TABLE quiz (
  id          SERIAL PRIMARY KEY,
  id_seance   INTEGER NOT NULL UNIQUE REFERENCES seance(id) ON DELETE CASCADE,
  titre       VARCHAR(200) NOT NULL,
  cree_par    INTEGER REFERENCES membre(id) ON DELETE SET NULL,
  cree_le     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE quiz_question (
  id        SERIAL PRIMARY KEY,
  id_quiz   INTEGER NOT NULL REFERENCES quiz(id) ON DELETE CASCADE,
  enonce    TEXT NOT NULL,
  type      VARCHAR(10) NOT NULL DEFAULT 'unique' CHECK (type IN ('unique', 'multiple')),
  ordre     INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE quiz_choix (
  id           SERIAL PRIMARY KEY,
  id_question  INTEGER NOT NULL REFERENCES quiz_question(id) ON DELETE CASCADE,
  libelle      TEXT NOT NULL,
  est_correct  BOOLEAN NOT NULL DEFAULT FALSE,
  ordre        INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE quiz_reponse (
  id          SERIAL PRIMARY KEY,
  id_quiz     INTEGER NOT NULL REFERENCES quiz(id) ON DELETE CASCADE,
  id_membre   INTEGER NOT NULL REFERENCES membre(id) ON DELETE CASCADE,
  score       INTEGER NOT NULL,
  total       INTEGER NOT NULL,
  soumis_le   TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (id_quiz, id_membre)
);

CREATE TABLE quiz_reponse_choix (
  id_reponse  INTEGER NOT NULL REFERENCES quiz_reponse(id) ON DELETE CASCADE,
  id_choix    INTEGER NOT NULL REFERENCES quiz_choix(id) ON DELETE CASCADE,
  PRIMARY KEY (id_reponse, id_choix)
);