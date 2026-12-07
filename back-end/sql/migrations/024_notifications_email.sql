ALTER TABLE notification
  ADD COLUMN IF NOT EXISTS email_envoye BOOLEAN NOT NULL DEFAULT FALSE;

-- Les notifications déjà existantes ne doivent pas partir par e-mail
UPDATE notification SET email_envoye = TRUE;