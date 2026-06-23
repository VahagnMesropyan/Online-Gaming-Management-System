

USE otgtms;


-- List every team with its coach name and the game it plays.
SELECT
    t.name        AS team_name,
    t.country     AS team_country,
    c.real_name   AS coach_name,
    g.name        AS game_name
FROM team t
JOIN coach c ON c.coach_id = t.coach_id
JOIN game  g ON g.game_id  = t.game_id
ORDER BY g.name, t.name;


-- Show every match with both team names, score, venue and referee. Online matches show 'Online' for venue.
SELECT
    t_a.name                            AS team_a,
    m.score_a,
    m.score_b,
    t_b.name                            AS team_b,
    m.status,
    s.name                              AS stage_name,
    tn.name                             AS tournament_name,
    CASE WHEN v.name IS NULL
         THEN 'Online'
         ELSE v.name
    END                                 AS venue,
    CASE WHEN r.full_name IS NULL
         THEN 'N/A'
         ELSE r.full_name
    END                                 AS referee
FROM `match` m
JOIN team       t_a ON t_a.team_id      = m.team_a_id
JOIN team       t_b ON t_b.team_id      = m.team_b_id
JOIN stage      s   ON s.stage_id       = m.stage_id
JOIN tournament tn  ON tn.tournament_id = s.tournament_id
LEFT JOIN venue   v ON v.venue_id       = m.venue_id
LEFT JOIN referee r ON r.referee_id     = m.referee_id
WHERE tn.name LIKE '%2024%'
ORDER BY tn.name, m.scheduled_at;


-- List all players currently active on their team, showing player name, team, game and role.

SELECT
    p.username,
    p.real_name,
    t.name          AS team,
    g.name          AS game,
    rm.role,
    rm.joined_at
FROM roster_membership rm
JOIN player p ON p.player_id = rm.player_id
JOIN team   t ON t.team_id   = rm.team_id
JOIN game   g ON g.game_id   = t.game_id
WHERE rm.left_at IS NULL
  AND rm.role LIKE '%er'
ORDER BY g.name, t.name, rm.role;


-- Show all prizes that have been awarded, listing tournament, position, amount and winning team.


SELECT
    tn.name             AS tournament,
    pr.position         AS finishing_position,
    t.name              AS winning_team,
    pr.amount,
    pr.currency
FROM prize pr
JOIN tournament tn ON tn.tournament_id     = pr.tournament_id
JOIN team       t  ON t.team_id            = pr.awarded_to_team_id
WHERE pr.amount BETWEEN 5000 AND 25000
ORDER BY tn.name, pr.position;



-- For each tournament, how many teams registered, how many were accepted, and what is the prize pool?
SELECT
    tn.name                                         AS tournament,
    g.name                                          AS game,
    COUNT(r.registration_id)                        AS total_registrations,
    SUM(r.status = 'accepted')                      AS accepted_teams,
    SUM(r.status = 'pending')                       AS pending_teams,
    SUM(r.status = 'withdrawn')                     AS withdrawn_teams,
    CASE WHEN tn.prize_pool IS NULL
         THEN 0
         ELSE tn.prize_pool
    END                                             AS prize_pool
FROM tournament tn
JOIN game          g ON g.game_id        = tn.game_id
LEFT JOIN registration r ON r.tournament_id = tn.tournament_id
GROUP BY tn.tournament_id, tn.name, g.name, tn.prize_pool
ORDER BY tn.start_date;


-- For each player with match stats, show total kills, deaths, assists, K/D ratio and average kills per match.


SELECT
    p.username,
    p.real_name,
    g.name                                              AS game,
    COUNT(DISTINCT pms.match_id)                        AS matches_played,
    SUM(pms.kills)                                      AS total_kills,
    SUM(pms.deaths)                                     AS total_deaths,
    SUM(pms.assists)                                    AS total_assists,
    ROUND(
        SUM(pms.kills) / NULLIF(SUM(pms.deaths), 0)
    , 2)                                                AS kd_ratio,
    ROUND(AVG(pms.kills), 2)                            AS avg_kills_per_match
FROM player_match_stats pms
JOIN player p ON p.player_id = pms.player_id
JOIN game   g ON g.game_id   = p.game_id
GROUP BY p.player_id, p.username, p.real_name, g.name
ORDER BY total_kills DESC;


-- How many matches did each referee officiate and across how many different tournaments?

SELECT
    r.full_name                             AS referee,
    r.nationality,
    COUNT(m.match_id)                       AS matches_officiated,
    COUNT(DISTINCT s.tournament_id)         AS tournaments_covered
FROM referee r
JOIN `match` m ON m.referee_id  = r.referee_id
JOIN stage   s ON s.stage_id    = m.stage_id
GROUP BY r.referee_id, r.full_name, r.nationality
ORDER BY matches_officiated DESC;



-- For each organization, how many teams does it own across how many different games?

SELECT
    o.name                          AS organization,
    o.country,
    COUNT(t.team_id)                AS total_teams,
    COUNT(DISTINCT t.game_id)       AS games_represented
FROM organization o
JOIN team t ON t.org_id = o.org_id
GROUP BY o.org_id, o.name, o.country
ORDER BY total_teams DESC;


-- Which teams have won more than 2 matches?
SELECT
    t.name          AS team,
    g.name          AS game,
    COUNT(*)        AS total_wins
FROM `match` m
JOIN team t ON (t.team_id = m.team_a_id AND m.score_a > m.score_b)
            OR (t.team_id = m.team_b_id AND m.score_b > m.score_a)
JOIN game g ON g.game_id = t.game_id
WHERE m.status = 'completed'
GROUP BY t.team_id, t.name, g.name
HAVING total_wins > 2
ORDER BY total_wins DESC;


-- Which tournaments have more than 2 sponsors?
SELECT
    tn.name                         AS tournament,
    COUNT(ts.sponsorship_id)        AS sponsor_count,
    SUM(ts.contract_value)          AS total_sponsorship_value
FROM tournament tn
JOIN tournament_sponsorship ts ON ts.tournament_id = tn.tournament_id
GROUP BY tn.tournament_id, tn.name
HAVING sponsor_count > 2
ORDER BY sponsor_count DESC;


-- Which players have played for more than one team?
SELECT
    p.username                          AS player,
    p.real_name,
    g.name                              AS game,
    COUNT(DISTINCT rm.team_id)          AS teams_played_for,
    MIN(rm.joined_at)                   AS career_start
FROM roster_membership rm
JOIN player p ON p.player_id = rm.player_id
JOIN game   g ON g.game_id   = p.game_id
GROUP BY p.player_id, p.username, p.real_name, g.name
HAVING teams_played_for > 1
ORDER BY teams_played_for DESC;


-- Which teams have never received any sanction?
SELECT
    t.name      AS team,
    g.name      AS game,
    t.country
FROM team t
JOIN game g ON g.game_id = t.game_id
WHERE NOT EXISTS (
    SELECT 1
    FROM sanction s
    WHERE s.team_id = t.team_id
)
ORDER BY g.name, t.name;


-- Which tournaments had at least one physical venue match?
SELECT
    tn.name     AS tournament,
    g.name      AS game,
    tn.status
FROM tournament tn
JOIN game g ON g.game_id = tn.game_id
WHERE EXISTS (
    SELECT 1
    FROM stage   s
    JOIN `match` m ON m.stage_id = s.stage_id
    WHERE s.tournament_id = tn.tournament_id
      AND m.venue_id IS NOT NULL
)
ORDER BY tn.start_date;


-- Show all players who have no recorded match stats.
SELECT
    p.username,
    p.real_name,
    g.name      AS game,
    t.name      AS current_team
FROM player p
JOIN game g ON g.game_id = p.game_id
JOIN roster_membership rm ON rm.player_id = p.player_id
                          AND rm.left_at  IS NULL
JOIN team t ON t.team_id = rm.team_id
WHERE p.player_id NOT IN (
    SELECT DISTINCT player_id
    FROM player_match_stats
)
ORDER BY g.name, t.name, p.username;


-- List all teams that played in a tournament
SELECT DISTINCT
    t.name      AS team,
    g.name      AS game,
    t.country
FROM team t
JOIN game g ON g.game_id = t.game_id
WHERE t.team_id IN (
    SELECT r.team_id
    FROM registration r
    WHERE r.status = 'accepted'
      AND r.tournament_id IN (
          SELECT ts.tournament_id
          FROM tournament_sponsorship ts
          JOIN sponsor sp ON sp.sponsor_id = ts.sponsor_id
          WHERE sp.name = 'ArmTech Solutions'
      )
)
ORDER BY g.name, t.name;


-- Rank all teams within each tournament by points
SELECT
    tn.name                         AS tournament,
    t.name                          AS team,
    st.wins,
    st.losses,
    st.draws,
    st.points,
    RANK() OVER (
        PARTITION BY st.tournament_id
        ORDER BY st.points DESC,
                 st.wins   DESC,
                 st.losses ASC
    )                               AS `rank`
FROM standing st
JOIN tournament tn ON tn.tournament_id = st.tournament_id
JOIN team       t  ON t.team_id        = st.team_id
ORDER BY tn.name, `rank`;


-- Within each tournament rank teams by points using
WITH player_totals AS (
    SELECT
        p.player_id,
        p.username,
        p.real_name,
        g.game_id,
        g.name                          AS game,
        SUM(pms.kills)                  AS total_kills,
        SUM(pms.deaths)                 AS total_deaths,
        COUNT(DISTINCT pms.match_id)    AS matches_played
    FROM player_match_stats pms
    JOIN player p ON p.player_id = pms.player_id
    JOIN game   g ON g.game_id   = p.game_id
    GROUP BY p.player_id, p.username, p.real_name,
             g.game_id, g.name
),
ranked AS (
    SELECT
        *,
        RANK() OVER (
            PARTITION BY game_id
            ORDER BY total_kills DESC
        ) AS kill_rank
    FROM player_totals
)
SELECT
    game,
    username        AS top_fragger,
    real_name,
    total_kills,
    total_deaths,
    matches_played
FROM ranked
WHERE kill_rank = 1
ORDER BY game;


-- Using a CTE, find the top scorer by kills in each
WITH match_counts AS (
    SELECT
        s.tournament_id,
        COUNT(m.match_id)   AS total_matches
    FROM stage   s
    JOIN `match` m ON m.stage_id = s.stage_id
    WHERE m.status = 'completed'
    GROUP BY s.tournament_id
),
map_counts AS (
    SELECT
        s.tournament_id,
        COUNT(mm.map_number) AS total_maps
    FROM stage     s
    JOIN `match`   m  ON m.stage_id  = s.stage_id
    JOIN match_map mm ON mm.match_id = m.match_id
    GROUP BY s.tournament_id
)
SELECT
    tn.name                 AS tournament,
    tn.status,
    mc.total_matches,
    mp.total_maps,
    CASE
        WHEN mc.total_matches >= 8 THEN 'High Activity'
        WHEN mc.total_matches >= 4 THEN 'Medium Activity'
        ELSE 'Low Activity'
    END                     AS activity_level
FROM tournament tn
JOIN match_counts mc ON mc.tournament_id = tn.tournament_id
JOIN map_counts   mp ON mp.tournament_id = tn.tournament_id
ORDER BY mc.total_matches DESC;


-- Extract game-specific stats from the JSON column
SELECT
    p.username,
    g.name                                              AS game,
    t.name                                              AS team,
    pms.match_id,
    pms.kills,
    pms.deaths,
    pms.assists,
    CASE WHEN g.name = 'Counter-Strike 2'
         THEN JSON_EXTRACT(pms.extra_stats, '$.adr')
         ELSE NULL
    END                                                 AS adr,
    CASE WHEN g.name = 'Counter-Strike 2'
         THEN JSON_EXTRACT(pms.extra_stats, '$.headshots')
         ELSE NULL
    END                                                 AS headshots,
    CASE WHEN g.name = 'Dota 2'
         THEN JSON_EXTRACT(pms.extra_stats, '$.gpm')
         ELSE NULL
    END                                                 AS gpm,
    CASE WHEN g.name = 'Dota 2'
         THEN JSON_EXTRACT(pms.extra_stats, '$.xpm')
         ELSE NULL
    END                                                 AS xpm,
    CASE WHEN g.name = 'Valorant'
         THEN JSON_EXTRACT(pms.extra_stats, '$.acs')
         ELSE NULL
    END                                                 AS acs,
    CASE WHEN g.name = 'Valorant'
         THEN JSON_EXTRACT(pms.extra_stats, '$.first_bloods')
         ELSE NULL
    END                                                 AS first_bloods
FROM player_match_stats pms
JOIN player p  ON p.player_id  = pms.player_id
JOIN game   g  ON g.game_id    = p.game_id
JOIN roster_membership rm ON rm.player_id = p.player_id
                          AND rm.left_at  IS NULL
JOIN team   t  ON t.team_id    = rm.team_id
ORDER BY g.name, t.name, pms.kills DESC;


-- Get a unique list of all countries represented by
SELECT country FROM team
UNION
SELECT country FROM organization
ORDER BY country;


SET SQL_SAFE_UPDATES = 0;

START TRANSACTION;

DELETE FROM tournament_sponsorship
WHERE contract_value < 2000;

SELECT COUNT(*) AS remaining_sponsorships FROM tournament_sponsorship;

ROLLBACK WORK;

SET SQL_SAFE_UPDATES = 1;

SELECT COUNT(*) AS restored_sponsorships FROM tournament_sponsorship;


-- Bulk-insert standing rows for all accepted teams
INSERT INTO standing (tournament_id, team_id, wins, losses, draws, points)
SELECT
    r.tournament_id,
    r.team_id,
    0, 0, 0, 0
FROM registration r
WHERE r.tournament_id = 4
  AND r.status        = 'accepted'
  AND r.team_id NOT IN (
      SELECT team_id
      FROM standing
      WHERE tournament_id = 4
  );


-- Show all referees including those not yet assigned
SELECT
    r.full_name                                     AS referee,
    r.nationality,
    COUNT(m.match_id)                               AS assigned_matches
FROM `match` m
RIGHT JOIN referee r ON r.referee_id = m.referee_id
GROUP BY r.referee_id, r.full_name, r.nationality
ORDER BY assigned_matches DESC;
