-- Standing: auto-update after match completed
CREATE TRIGGER trg_standing_update_after_match
AFTER UPDATE ON `match`
FOR EACH ROW
BEGIN
  DECLARE winner_id      BIGINT UNSIGNED DEFAULT NULL;
  DECLARE loser_id       BIGINT UNSIGNED DEFAULT NULL;
  DECLARE v_tournament   BIGINT UNSIGNED DEFAULT NULL;

  IF NEW.status = 'completed' AND OLD.status <> 'completed' THEN

    IF NEW.score_a > NEW.score_b THEN
      SET winner_id = NEW.team_a_id;
      SET loser_id  = NEW.team_b_id;
    ELSEIF NEW.score_b > NEW.score_a THEN
      SET winner_id = NEW.team_b_id;
      SET loser_id  = NEW.team_a_id;
    END IF;

    SELECT tournament_id
      INTO v_tournament
      FROM stage
     WHERE stage_id = NEW.stage_id;

    IF winner_id IS NOT NULL THEN
      UPDATE standing
         SET wins   = wins + 1,
             points = points + 3
       WHERE tournament_id = v_tournament
         AND team_id       = winner_id;

      UPDATE standing
         SET losses = losses + 1
       WHERE tournament_id = v_tournament
         AND team_id       = loser_id;
    ELSE
      UPDATE standing
         SET draws  = draws + 1,
             points = points + 1
       WHERE tournament_id = v_tournament
         AND team_id IN (NEW.team_a_id, NEW.team_b_id);
    END IF;

  END IF;
END$$