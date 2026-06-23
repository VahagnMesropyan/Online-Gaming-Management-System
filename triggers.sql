

USE otgtms;

DELIMITER $$

CREATE TRIGGER trg_registration_deadline_check
BEFORE INSERT ON registration
FOR EACH ROW
BEGIN
    DECLARE v_deadline  DATETIME;
    DECLARE v_status    VARCHAR(20);

    SELECT registration_deadline, status
      INTO v_deadline, v_status
      FROM tournament
     WHERE tournament_id = NEW.tournament_id;

    IF v_status NOT IN ('upcoming', 'ongoing') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Cannot register: tournament is not open for registration.';
    END IF;


    IF CURRENT_TIMESTAMP > v_deadline THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Cannot register: tournament registration deadline has passed.';
    END IF;
END$$


CREATE TRIGGER trg_registration_auto_standing
AFTER UPDATE ON registration
FOR EACH ROW
BEGIN
    DECLARE v_existing  INT DEFAULT 0;

    IF NEW.status = 'accepted' AND OLD.status <> 'accepted' THEN

       
        SELECT COUNT(*)
          INTO v_existing
          FROM standing
         WHERE tournament_id = NEW.tournament_id
           AND team_id       = NEW.team_id;


        IF v_existing = 0 THEN
            INSERT INTO standing
                (tournament_id, team_id, wins, losses, draws, points)
            VALUES
                (NEW.tournament_id, NEW.team_id, 0, 0, 0, 0);
        END IF;

    END IF;
END$$



CREATE TRIGGER trg_team_coach_mandatory_insert
BEFORE INSERT ON team
FOR EACH ROW
BEGIN
    IF NEW.coach_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Every team must have a coach assigned at creation.';
    END IF;
END$$


CREATE TRIGGER trg_team_coach_mandatory_update
BEFORE UPDATE ON team
FOR EACH ROW
BEGIN
    IF NEW.coach_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Cannot remove coach: a coach is mandatory at all times.';
    END IF;
END$$



CREATE TRIGGER trg_tournament_delete_block
BEFORE DELETE ON tournament
FOR EACH ROW
BEGIN
    DECLARE v_match_count  INT DEFAULT 0;

    SELECT COUNT(*)
      INTO v_match_count
      FROM `match` m
      JOIN stage   s ON s.stage_id = m.stage_id
     WHERE s.tournament_id = OLD.tournament_id
       AND m.status IN ('completed', 'ongoing');

    IF v_match_count > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Cannot delete tournament: matches have been played. Set status to cancelled instead.';
    END IF;
END$$



CREATE TRIGGER trg_prize_validate_position
BEFORE INSERT ON prize
FOR EACH ROW
BEGIN
    DECLARE v_team_count  INT DEFAULT 0;

    IF NEW.amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Prize amount must be greater than zero.';
    END IF;

    SELECT COUNT(*)
      INTO v_team_count
      FROM registration
     WHERE tournament_id = NEW.tournament_id
       AND status        = 'accepted';

    IF v_team_count > 0 AND NEW.position > v_team_count THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT =
                'Prize position exceeds the number of accepted teams.';
    END IF;
END$$

DELIMITER ;



SHOW TRIGGERS FROM otgtms;
