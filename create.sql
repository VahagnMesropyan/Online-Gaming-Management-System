
DROP DATABASE IF EXISTS otgtms;
CREATE DATABASE otgtms;

USE otgtms;

-- Under this dection is the creation of the independant tables

CREATE TABLE game (
  game_id          BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT,
  name             VARCHAR(100)      NOT NULL,
  genre            VARCHAR(50)       NOT NULL,
  max_roster_size  TINYINT UNSIGNED  NOT NULL,
  min_roster_size  TINYINT UNSIGNED  NOT NULL,

  CONSTRAINT pk_game PRIMARY KEY (game_id),
  CONSTRAINT ak_game_name UNIQUE (name),
  CONSTRAINT chk_game_roster_sizes CHECK (min_roster_size <= max_roster_size),
  CONSTRAINT chk_game_min_roster   CHECK (min_roster_size >= 1)
);


CREATE TABLE organization (
  org_id        BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  name          VARCHAR(150)     NOT NULL,
  country       VARCHAR(100)     NOT NULL,
  founded_date  DATE,
  website       VARCHAR(255),

  CONSTRAINT pk_organization PRIMARY KEY (org_id),
  CONSTRAINT ak_organization_name UNIQUE (name)
);


CREATE TABLE coach (
  coach_id        BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  username        VARCHAR(80)      NOT NULL,
  real_name       VARCHAR(150)     NOT NULL,
  date_of_birth   DATE,
  nationality     VARCHAR(100),
  license_number  VARCHAR(80)      NOT NULL,

  CONSTRAINT pk_coach PRIMARY KEY (coach_id),
  CONSTRAINT ak_coach_username       UNIQUE (username),
  CONSTRAINT ak_coach_license_number UNIQUE (license_number)
);


CREATE TABLE sponsor (
  sponsor_id     BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  name           VARCHAR(150)     NOT NULL,
  industry       VARCHAR(100),
  website        VARCHAR(255),
  contact_email  VARCHAR(255),

  CONSTRAINT pk_sponsor PRIMARY KEY (sponsor_id),
  CONSTRAINT ak_sponsor_name UNIQUE (name)
);


CREATE TABLE venue (
  venue_id  BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  name      VARCHAR(150)     NOT NULL,
  city      VARCHAR(100)     NOT NULL,
  country   VARCHAR(100)     NOT NULL,
  capacity  INT UNSIGNED,

  CONSTRAINT pk_venue PRIMARY KEY (venue_id),
  CONSTRAINT ak_venue_name UNIQUE (name)
);


CREATE TABLE referee (
  referee_id      BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  full_name       VARCHAR(150)     NOT NULL,
  license_number  VARCHAR(80)      NOT NULL,
  nationality     VARCHAR(100),

  CONSTRAINT pk_referee PRIMARY KEY (referee_id),
  CONSTRAINT ak_referee_license_number UNIQUE (license_number)
);


-- This section depends on the section above

CREATE TABLE team (
  team_id       BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  name          VARCHAR(150)     NOT NULL,
  country       VARCHAR(100)     NOT NULL,
  founded_date  DATE,
  org_id        BIGINT UNSIGNED,
  game_id       BIGINT UNSIGNED  NOT NULL,
  coach_id      BIGINT UNSIGNED  NOT NULL,

  CONSTRAINT pk_team       PRIMARY KEY (team_id),
  CONSTRAINT ak_team_name  UNIQUE (name),
  CONSTRAINT ak_team_coach UNIQUE (coach_id),

  CONSTRAINT fk_team_org
    FOREIGN KEY (org_id)
    REFERENCES organization (org_id)
    ON DELETE SET NULL
    ON UPDATE RESTRICT,

  CONSTRAINT fk_team_game
    FOREIGN KEY (game_id)
    REFERENCES game (game_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT,

  CONSTRAINT fk_team_coach
    FOREIGN KEY (coach_id)
    REFERENCES coach (coach_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT
);


CREATE TABLE player (
  player_id      BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  username       VARCHAR(80)      NOT NULL,
  real_name      VARCHAR(150)     NOT NULL,
  date_of_birth  DATE,
  nationality    VARCHAR(100),
  game_id        BIGINT UNSIGNED  NOT NULL,

  CONSTRAINT pk_player          PRIMARY KEY (player_id),
  CONSTRAINT ak_player_username UNIQUE (username),

  CONSTRAINT fk_player_game
    FOREIGN KEY (game_id)
    REFERENCES game (game_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT
);


CREATE TABLE tournament (
  tournament_id          BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT,
  name                   VARCHAR(200)      NOT NULL,
  game_id                BIGINT UNSIGNED   NOT NULL,
  start_date             DATE              NOT NULL,
  end_date               DATE              NOT NULL,
  registration_deadline  DATETIME          NOT NULL,
  status                 ENUM('upcoming','ongoing','completed','cancelled')
                                           NOT NULL DEFAULT 'upcoming',
  prize_pool             DECIMAL(12,2),

  CONSTRAINT pk_tournament      PRIMARY KEY (tournament_id),
  CONSTRAINT ak_tournament_name UNIQUE (name),

  CONSTRAINT chk_tournament_dates
    CHECK (start_date <= end_date),
  CONSTRAINT chk_tournament_deadline
    CHECK (registration_deadline < start_date),
  CONSTRAINT chk_tournament_prize
    CHECK (prize_pool IS NULL OR prize_pool >= 0),

  CONSTRAINT fk_tournament_game
    FOREIGN KEY (game_id)
    REFERENCES game (game_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT
);


CREATE TABLE sanction (
  sanction_id    BIGINT UNSIGNED    NOT NULL AUTO_INCREMENT,
  sanction_type  ENUM('ban','fine') NOT NULL,
  reason         TEXT               NOT NULL,
  issued_at      DATETIME           NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at     DATETIME,
  amount         DECIMAL(10,2),
  team_id        BIGINT UNSIGNED,
  player_id      BIGINT UNSIGNED,

  CONSTRAINT pk_sanction PRIMARY KEY (sanction_id),
  CONSTRAINT chk_sanction_amount
    CHECK (amount IS NULL OR amount > 0),

  CONSTRAINT fk_sanction_team
    FOREIGN KEY (team_id)
    REFERENCES team (team_id)
    ON DELETE SET NULL
    ON UPDATE RESTRICT,

  CONSTRAINT fk_sanction_player
    FOREIGN KEY (player_id)
    REFERENCES player (player_id)
    ON DELETE SET NULL
    ON UPDATE RESTRICT
);



-- This section depends on the section above

CREATE TABLE roster_membership (
  membership_id  BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  player_id      BIGINT UNSIGNED  NOT NULL,
  team_id        BIGINT UNSIGNED  NOT NULL,
  joined_at      DATE             NOT NULL,
  left_at        DATE,
  role           VARCHAR(80),

  CONSTRAINT pk_roster_membership PRIMARY KEY (membership_id),
  CONSTRAINT ak_roster_membership_natural
    UNIQUE (player_id, team_id, joined_at),
  CONSTRAINT chk_roster_membership_dates
    CHECK (left_at IS NULL OR left_at >= joined_at),

  CONSTRAINT fk_roster_membership_player
    FOREIGN KEY (player_id)
    REFERENCES player (player_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT,

  CONSTRAINT fk_roster_membership_team
    FOREIGN KEY (team_id)
    REFERENCES team (team_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT
);


CREATE TABLE registration (
  registration_id  BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  team_id          BIGINT UNSIGNED  NOT NULL,
  tournament_id    BIGINT UNSIGNED  NOT NULL,
  status           ENUM('pending','accepted','rejected','withdrawn')
                                    NOT NULL DEFAULT 'pending',
  registered_at    DATETIME         NOT NULL DEFAULT CURRENT_TIMESTAMP,

  CONSTRAINT pk_registration PRIMARY KEY (registration_id),
  CONSTRAINT ak_registration_natural
    UNIQUE (team_id, tournament_id),

  CONSTRAINT fk_registration_team
    FOREIGN KEY (team_id)
    REFERENCES team (team_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT,

  CONSTRAINT fk_registration_tournament
    FOREIGN KEY (tournament_id)
    REFERENCES tournament (tournament_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT
);


CREATE TABLE tournament_sponsorship (
  sponsorship_id  BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  tournament_id   BIGINT UNSIGNED  NOT NULL,
  sponsor_id      BIGINT UNSIGNED  NOT NULL,
  tier            ENUM('title','gold','silver','bronze') NOT NULL,
  contract_value  DECIMAL(12,2),

  CONSTRAINT pk_tournament_sponsorship PRIMARY KEY (sponsorship_id),
  CONSTRAINT ak_tournament_sponsorship_natural
    UNIQUE (tournament_id, sponsor_id),
  CONSTRAINT chk_sponsorship_contract
    CHECK (contract_value IS NULL OR contract_value > 0),

  CONSTRAINT fk_sponsorship_tournament
    FOREIGN KEY (tournament_id)
    REFERENCES tournament (tournament_id)
    ON DELETE CASCADE
    ON UPDATE RESTRICT,

  CONSTRAINT fk_sponsorship_sponsor
    FOREIGN KEY (sponsor_id)
    REFERENCES sponsor (sponsor_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT
);


CREATE TABLE stage (
  stage_id        BIGINT UNSIGNED       NOT NULL AUTO_INCREMENT,
  tournament_id   BIGINT UNSIGNED       NOT NULL,
  name            VARCHAR(100)          NOT NULL,
  stage_type      ENUM('group','playoff') NOT NULL,
  sequence_order  TINYINT UNSIGNED      NOT NULL,

  CONSTRAINT pk_stage PRIMARY KEY (stage_id),
  CONSTRAINT ak_stage_sequence
    UNIQUE (tournament_id, sequence_order),

  CONSTRAINT fk_stage_tournament
    FOREIGN KEY (tournament_id)
    REFERENCES tournament (tournament_id)
    ON DELETE CASCADE
    ON UPDATE RESTRICT
);


CREATE TABLE standing (
  standing_id    BIGINT UNSIGNED    NOT NULL AUTO_INCREMENT,
  tournament_id  BIGINT UNSIGNED    NOT NULL,
  team_id        BIGINT UNSIGNED    NOT NULL,
  wins           SMALLINT UNSIGNED  NOT NULL DEFAULT 0,
  losses         SMALLINT UNSIGNED  NOT NULL DEFAULT 0,
  draws          SMALLINT UNSIGNED  NOT NULL DEFAULT 0,
  points         SMALLINT UNSIGNED  NOT NULL DEFAULT 0,
  updated_at     TIMESTAMP          NOT NULL
                   DEFAULT CURRENT_TIMESTAMP
                   ON UPDATE CURRENT_TIMESTAMP,

  CONSTRAINT pk_standing PRIMARY KEY (standing_id),
  CONSTRAINT ak_standing_natural
    UNIQUE (tournament_id, team_id),

  CONSTRAINT fk_standing_tournament
    FOREIGN KEY (tournament_id)
    REFERENCES tournament (tournament_id)
    ON DELETE CASCADE
    ON UPDATE RESTRICT,

  CONSTRAINT fk_standing_team
    FOREIGN KEY (team_id)
    REFERENCES team (team_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT
);


CREATE TABLE prize (
  prize_id            BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  tournament_id       BIGINT UNSIGNED  NOT NULL,
  position            TINYINT UNSIGNED NOT NULL,
  amount              DECIMAL(12,2)    NOT NULL,
  currency            CHAR(3)          NOT NULL DEFAULT 'USD',
  awarded_to_team_id  BIGINT UNSIGNED,

  CONSTRAINT pk_prize PRIMARY KEY (prize_id),
  CONSTRAINT ak_prize_natural
    UNIQUE (tournament_id, position),
  CONSTRAINT chk_prize_position CHECK (position >= 1),
  CONSTRAINT chk_prize_amount   CHECK (amount > 0),

  CONSTRAINT fk_prize_tournament
    FOREIGN KEY (tournament_id)
    REFERENCES tournament (tournament_id)
    ON DELETE CASCADE
    ON UPDATE RESTRICT,

  CONSTRAINT fk_prize_team
    FOREIGN KEY (awarded_to_team_id)
    REFERENCES team (team_id)
    ON DELETE SET NULL
    ON UPDATE RESTRICT
);


-- This section depends on the section above

CREATE TABLE `match` (
  match_id      BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT,
  stage_id      BIGINT UNSIGNED   NOT NULL,
  team_a_id     BIGINT UNSIGNED   NOT NULL,
  team_b_id     BIGINT UNSIGNED   NOT NULL,
  scheduled_at  DATETIME          NOT NULL,
  best_of       TINYINT UNSIGNED  NOT NULL,
  score_a       TINYINT UNSIGNED  NOT NULL DEFAULT 0,
  score_b       TINYINT UNSIGNED  NOT NULL DEFAULT 0,
  status        ENUM('scheduled','ongoing','completed','cancelled')
                                  NOT NULL DEFAULT 'scheduled',
  venue_id      BIGINT UNSIGNED,
  referee_id    BIGINT UNSIGNED,

  CONSTRAINT pk_match PRIMARY KEY (match_id),

  CONSTRAINT chk_match_teams_differ
    CHECK (team_a_id <> team_b_id),
  CONSTRAINT chk_match_best_of
    CHECK (best_of IN (1, 3, 5)),

  CONSTRAINT fk_match_stage
    FOREIGN KEY (stage_id)
    REFERENCES stage (stage_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT,

  CONSTRAINT fk_match_team_a
    FOREIGN KEY (team_a_id)
    REFERENCES team (team_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT,

  CONSTRAINT fk_match_team_b
    FOREIGN KEY (team_b_id)
    REFERENCES team (team_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT,

  CONSTRAINT fk_match_venue
    FOREIGN KEY (venue_id)
    REFERENCES venue (venue_id)
    ON DELETE SET NULL
    ON UPDATE RESTRICT,

  CONSTRAINT fk_match_referee
    FOREIGN KEY (referee_id)
    REFERENCES referee (referee_id)
    ON DELETE SET NULL
    ON UPDATE RESTRICT
);



-- This section depends on Match

CREATE TABLE match_map (
  match_id          BIGINT UNSIGNED   NOT NULL,
  map_number        TINYINT UNSIGNED  NOT NULL,
  map_name          VARCHAR(100),
  score_a           SMALLINT UNSIGNED,
  score_b           SMALLINT UNSIGNED,
  duration_minutes  SMALLINT UNSIGNED,
  winner_team_id    BIGINT UNSIGNED,

  CONSTRAINT pk_match_map PRIMARY KEY (match_id, map_number),
  CONSTRAINT chk_match_map_number CHECK (map_number >= 1),

  CONSTRAINT fk_match_map_match
    FOREIGN KEY (match_id)
    REFERENCES `match` (match_id)
    ON DELETE CASCADE
    ON UPDATE RESTRICT,

  CONSTRAINT fk_match_map_winner
    FOREIGN KEY (winner_team_id)
    REFERENCES team (team_id)
    ON DELETE SET NULL
    ON UPDATE RESTRICT
);


CREATE TABLE player_match_stats (
  stat_id      BIGINT UNSIGNED    NOT NULL AUTO_INCREMENT,
  match_id     BIGINT UNSIGNED    NOT NULL,
  player_id    BIGINT UNSIGNED    NOT NULL,
  kills        SMALLINT UNSIGNED  NOT NULL DEFAULT 0,
  deaths       SMALLINT UNSIGNED  NOT NULL DEFAULT 0,
  assists      SMALLINT UNSIGNED  NOT NULL DEFAULT 0,
  extra_stats  JSON,

  CONSTRAINT pk_player_match_stats PRIMARY KEY (stat_id),
  CONSTRAINT ak_player_match_stats_natural
    UNIQUE (match_id, player_id),

  CONSTRAINT fk_pms_match
    FOREIGN KEY (match_id)
    REFERENCES `match` (match_id)
    ON DELETE CASCADE
    ON UPDATE RESTRICT,

  CONSTRAINT fk_pms_player
    FOREIGN KEY (player_id)
    REFERENCES player (player_id)
    ON DELETE RESTRICT
    ON UPDATE RESTRICT
);


ALTER TABLE sponsor ADD COLUMN social_media VARCHAR(150);
ALTER TABLE sponsor DROP COLUMN social_media;


-- Below are some basic triggers

DELIMITER $$

CREATE TRIGGER trg_sanction_xor_insert
BEFORE INSERT ON sanction
FOR EACH ROW
BEGIN
  IF NOT ((NEW.team_id IS NULL) <> (NEW.player_id IS NULL)) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT =
        'Sanction must target exactly one of team_id or player_id.';
  END IF;
END$$

CREATE TRIGGER trg_sanction_xor_update
BEFORE UPDATE ON sanction
FOR EACH ROW
BEGIN
  IF NOT ((NEW.team_id IS NULL) <> (NEW.player_id IS NULL)) THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT =
        'Sanction must target exactly one of team_id or player_id.';
  END IF;
END$$

-- Match teams must differ 
CREATE TRIGGER trg_match_teams_differ_insert
BEFORE INSERT ON `match`
FOR EACH ROW
BEGIN
  IF NEW.team_a_id = NEW.team_b_id THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT =
        'A match cannot have the same team on both sides.';
  END IF;
END$$

CREATE TRIGGER trg_match_teams_differ_update
BEFORE UPDATE ON `match`
FOR EACH ROW
BEGIN
  IF NEW.team_a_id = NEW.team_b_id THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT =
        'A match cannot have the same team on both sides.';
  END IF;
END$$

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

DELIMITER ;

SHOW TABLES;
