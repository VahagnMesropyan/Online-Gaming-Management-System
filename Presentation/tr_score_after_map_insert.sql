-- Match score is recomputed after each map insert 
CREATE TRIGGER trg_match_score_after_map_insert
AFTER INSERT ON match_map
FOR EACH ROW
BEGIN
  DECLARE v_team_a_id  BIGINT UNSIGNED;
  DECLARE v_team_b_id  BIGINT UNSIGNED;
  DECLARE v_score_a    TINYINT UNSIGNED;
  DECLARE v_score_b    TINYINT UNSIGNED;

  SELECT team_a_id, team_b_id
    INTO v_team_a_id, v_team_b_id
    FROM `match`
   WHERE match_id = NEW.match_id;

  SELECT COUNT(*) INTO v_score_a
    FROM match_map
   WHERE match_id       = NEW.match_id
     AND winner_team_id = v_team_a_id;

  SELECT COUNT(*) INTO v_score_b
    FROM match_map
   WHERE match_id       = NEW.match_id
     AND winner_team_id = v_team_b_id;

  UPDATE `match`
     SET score_a = v_score_a,
         score_b = v_score_b
   WHERE match_id = NEW.match_id;
END$$