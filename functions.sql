

USE otgtms;

DELIMITER $$


CREATE FUNCTION fn_team_winrate (
    p_team_id  BIGINT UNSIGNED
)
RETURNS DECIMAL(5,2)
BEGIN
    DECLARE v_total  INT UNSIGNED DEFAULT 0;
    DECLARE v_wins   INT UNSIGNED DEFAULT 0;

    SELECT
        COUNT(*),
        SUM(
            CASE
                WHEN team_a_id = p_team_id AND score_a > score_b THEN 1
                WHEN team_b_id = p_team_id AND score_b > score_a THEN 1
                ELSE 0
            END
        )
    INTO v_total, v_wins
    FROM `match`
    WHERE status = 'completed'
      AND (team_a_id = p_team_id OR team_b_id = p_team_id);

    IF v_total = 0 THEN
        RETURN 0.00;
    END IF;

    RETURN ROUND(100.0 * v_wins / v_total, 2);
END$$



CREATE FUNCTION fn_player_kd_ratio (
    p_player_id      BIGINT UNSIGNED,
    p_tournament_id  BIGINT UNSIGNED
)
RETURNS DECIMAL(6,2)
BEGIN
    DECLARE v_kills   INT UNSIGNED DEFAULT 0;
    DECLARE v_deaths  INT UNSIGNED DEFAULT 0;

    IF p_tournament_id IS NULL THEN
        SELECT SUM(kills), SUM(deaths)
          INTO v_kills, v_deaths
          FROM player_match_stats
         WHERE player_id = p_player_id;
    ELSE
        SELECT SUM(pms.kills), SUM(pms.deaths)
          INTO v_kills, v_deaths
          FROM player_match_stats pms
          JOIN `match` m ON m.match_id = pms.match_id
          JOIN stage   s ON s.stage_id = m.stage_id
         WHERE pms.player_id    = p_player_id
           AND s.tournament_id  = p_tournament_id;
    END IF;

    IF v_deaths = 0 OR v_deaths IS NULL THEN
        RETURN CASE WHEN v_kills IS NULL THEN 0 ELSE v_kills END;
    END IF;

    RETURN ROUND(v_kills / v_deaths, 2);
END$$

CREATE FUNCTION fn_tournament_total_prize (
    p_tournament_id  BIGINT UNSIGNED
)
RETURNS DECIMAL(14,2)
BEGIN
    DECLARE v_total  DECIMAL(14,2) DEFAULT 0.00;

    SELECT
        CASE WHEN SUM(amount) IS NULL THEN 0.00 ELSE SUM(amount) END
    INTO v_total
    FROM prize
    WHERE tournament_id = p_tournament_id;

    RETURN v_total;
END$$


CREATE FUNCTION fn_team_current_coach (
    p_team_id  BIGINT UNSIGNED
)
RETURNS BIGINT UNSIGNED
BEGIN
    DECLARE v_coach_id  BIGINT UNSIGNED DEFAULT NULL;

    SELECT coach_id
      INTO v_coach_id
      FROM team
     WHERE team_id = p_team_id;

    RETURN v_coach_id;
END$$

CREATE FUNCTION fn_match_winner (
    p_match_id  BIGINT UNSIGNED
)
RETURNS BIGINT UNSIGNED
BEGIN
    DECLARE v_team_a   BIGINT UNSIGNED;
    DECLARE v_team_b   BIGINT UNSIGNED;
    DECLARE v_score_a  TINYINT UNSIGNED;
    DECLARE v_score_b  TINYINT UNSIGNED;
    DECLARE v_status   VARCHAR(20);

    SELECT team_a_id, team_b_id, score_a, score_b, status
      INTO v_team_a, v_team_b, v_score_a, v_score_b, v_status
      FROM `match`
     WHERE match_id = p_match_id;

    IF v_status <> 'completed' THEN
        RETURN NULL;
    END IF;

    IF v_score_a > v_score_b THEN
        RETURN v_team_a;
    ELSEIF v_score_b > v_score_a THEN
        RETURN v_team_b;
    ELSE
        RETURN NULL;
    END IF;
END$$


CREATE FUNCTION fn_team_active_roster_size (
    p_team_id  BIGINT UNSIGNED
)
RETURNS INT UNSIGNED
BEGIN
    DECLARE v_size  INT UNSIGNED DEFAULT 0;

    SELECT COUNT(*)
      INTO v_size
      FROM roster_membership
     WHERE team_id = p_team_id
       AND left_at IS NULL;

    RETURN v_size;
END$$



CREATE FUNCTION fn_days_until_tournament (
    p_tournament_id  BIGINT UNSIGNED
)
RETURNS INT
BEGIN
    DECLARE v_start_date  DATE;
    DECLARE v_days        INT DEFAULT 0;

    SELECT start_date
      INTO v_start_date
      FROM tournament
     WHERE tournament_id = p_tournament_id;

    IF v_start_date IS NULL THEN
        RETURN NULL;
    END IF;

    SET v_days = DATEDIFF(v_start_date, CURRENT_DATE);

    IF v_days < 0 THEN
        RETURN 0;
    END IF;

    RETURN v_days;
END$$


CREATE FUNCTION fn_player_age (
    p_player_id  BIGINT UNSIGNED
)
RETURNS INT UNSIGNED
BEGIN
    DECLARE v_dob  DATE;
    DECLARE v_age  INT UNSIGNED DEFAULT 0;

    SELECT date_of_birth
      INTO v_dob
      FROM player
     WHERE player_id = p_player_id;

    IF v_dob IS NULL THEN
        RETURN NULL;
    END IF;

    SET v_age =
        YEAR(CURRENT_DATE) - YEAR(v_dob) -
        CASE
            WHEN (MONTH(CURRENT_DATE) < MONTH(v_dob))
              OR (MONTH(CURRENT_DATE) = MONTH(v_dob)
             AND DAY(CURRENT_DATE)   < DAY(v_dob))
            THEN 1
            ELSE 0
        END;

    RETURN v_age;
END$$

CREATE FUNCTION fn_team_total_prize_earnings (
    p_team_id  BIGINT UNSIGNED
)
RETURNS DECIMAL(14,2)
BEGIN
    DECLARE v_total  DECIMAL(14,2) DEFAULT 0.00;
 
    SELECT
        CASE WHEN SUM(amount) IS NULL THEN 0.00
             ELSE SUM(amount)
        END
    INTO v_total
    FROM prize
    WHERE awarded_to_team_id = p_team_id;
 
    RETURN v_total;
END$$
 
 
CREATE FUNCTION fn_tournament_match_count (
    p_tournament_id  BIGINT UNSIGNED
)
RETURNS INT UNSIGNED
BEGIN
    DECLARE v_count  INT UNSIGNED DEFAULT 0;
 
    SELECT COUNT(m.match_id)
      INTO v_count
      FROM `match` m
      JOIN stage   s ON s.stage_id = m.stage_id
     WHERE s.tournament_id = p_tournament_id
       AND m.status        = 'completed';
 
    RETURN v_count;
END$$
 

CREATE FUNCTION fn_player_total_matches (
    p_player_id  BIGINT UNSIGNED
)
RETURNS INT UNSIGNED
BEGIN
    DECLARE v_count  INT UNSIGNED DEFAULT 0;
 
    SELECT COUNT(DISTINCT match_id)
      INTO v_count
      FROM player_match_stats
     WHERE player_id = p_player_id;
 
    RETURN v_count;
END$$

DELIMITER ;



-- call every function to verify

SELECT
    t.name                          AS team,
    fn_team_winrate(t.team_id)      AS win_rate_pct
FROM team t
ORDER BY win_rate_pct DESC;

SELECT
    fn_player_kd_ratio(1, NULL)     AS career_kd,
    fn_player_kd_ratio(1, 1)        AS tournament_1_kd;

SELECT
    t.name                                          AS tournament,
    fn_tournament_total_prize(t.tournament_id)      AS defined_prize_total,
    t.prize_pool                                    AS headline_prize_pool
FROM tournament t
ORDER BY t.start_date;

SELECT
    t.name                                          AS team,
    c.real_name                                     AS coach
FROM team t
JOIN coach c ON c.coach_id = fn_team_current_coach(t.team_id)
ORDER BY t.name;

SELECT
    m.match_id,
    t_a.name                                        AS team_a,
    m.score_a,
    m.score_b,
    t_b.name                                        AS team_b,
    CASE
        WHEN fn_match_winner(m.match_id) IS NULL THEN 'Draw / Not completed'
        ELSE (SELECT name FROM team
               WHERE team_id = fn_match_winner(m.match_id))
    END                                             AS winner
FROM `match` m
JOIN team t_a ON t_a.team_id = m.team_a_id
JOIN team t_b ON t_b.team_id = m.team_b_id
WHERE m.status = 'completed'
ORDER BY m.match_id;

SELECT
    t.name                                          AS team,
    g.name                                          AS game,
    fn_team_active_roster_size(t.team_id)           AS active_players
FROM team t
JOIN game g ON g.game_id = t.game_id
ORDER BY g.name, t.name;

SELECT
    name                                            AS tournament,
    status,
    start_date,
    fn_days_until_tournament(tournament_id)         AS days_until_start
FROM tournament
ORDER BY start_date;

SELECT
    p.username,
    p.real_name,
    p.date_of_birth,
    fn_player_age(p.player_id)                      AS age
FROM player p
ORDER BY age ASC;


SELECT
    t.name                                              AS team,
    g.name                                              AS game,
    fn_team_total_prize_earnings(t.team_id)             AS total_prize_earned
FROM team t
JOIN game g ON g.game_id = t.game_id
ORDER BY total_prize_earned DESC;
 

SELECT
    name                                                AS tournament,
    status,
    fn_tournament_match_count(tournament_id)            AS completed_matches
FROM tournament
ORDER BY completed_matches DESC;
 

SELECT
    p.username,
    g.name                                              AS game,
    fn_player_total_matches(p.player_id)                AS career_matches
FROM player p
JOIN game g ON g.game_id = p.game_id
ORDER BY career_matches DESC
LIMIT 10;
