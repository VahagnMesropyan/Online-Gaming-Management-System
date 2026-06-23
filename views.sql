

USE otgtms;

CREATE OR REPLACE VIEW v_team_roster_current AS
SELECT
    t.team_id,
    t.name                                      AS team_name,
    t.country                                   AS team_country,
    g.name                                      AS game,
    p.player_id,
    p.username,
    p.real_name,
    p.nationality,
    rm.role,
    rm.joined_at,
    DATEDIFF(CURRENT_DATE, rm.joined_at)        AS days_on_team
FROM roster_membership rm
JOIN player p ON p.player_id = rm.player_id
JOIN team   t ON t.team_id   = rm.team_id
JOIN game   g ON g.game_id   = t.game_id
WHERE rm.left_at IS NULL
ORDER BY g.name, t.name, rm.role;


CREATE OR REPLACE VIEW v_tournament_standings AS
SELECT
    tn.tournament_id,
    tn.name                                     AS tournament,
    tn.status                                   AS tournament_status,
    g.name                                      AS game,
    RANK() OVER (
        PARTITION BY st.tournament_id
        ORDER BY st.points DESC,
                 st.wins   DESC,
                 st.losses ASC
    )                                           AS position,
    t.name                                      AS team,
    t.country,
    st.wins,
    st.losses,
    st.draws,
    st.points,
    st.updated_at                               AS last_updated
FROM standing st
JOIN tournament tn ON tn.tournament_id = st.tournament_id
JOIN team       t  ON t.team_id        = st.team_id
JOIN game       g  ON g.game_id        = tn.game_id;


CREATE OR REPLACE VIEW v_match_summary AS
SELECT
    m.match_id,
    tn.name                                     AS tournament,
    s.name                                      AS stage,
    s.stage_type,
    t_a.name                                    AS team_a,
    m.score_a,
    m.score_b,
    t_b.name                                    AS team_b,
    CASE
        WHEN m.score_a > m.score_b THEN t_a.name
        WHEN m.score_b > m.score_a THEN t_b.name
        ELSE 'Draw'
    END                                         AS winner,
    m.best_of,
    m.status,
    m.scheduled_at,
    CASE WHEN v.name IS NULL THEN 'Online' ELSE v.name END  AS venue,
    CASE WHEN r.full_name IS NULL THEN 'N/A' ELSE r.full_name END AS referee
FROM `match` m
JOIN stage      s   ON s.stage_id       = m.stage_id
JOIN tournament tn  ON tn.tournament_id = s.tournament_id
JOIN team       t_a ON t_a.team_id      = m.team_a_id
JOIN team       t_b ON t_b.team_id      = m.team_b_id
LEFT JOIN venue   v ON v.venue_id       = m.venue_id
LEFT JOIN referee r ON r.referee_id     = m.referee_id;


CREATE OR REPLACE VIEW v_player_career_stats AS
SELECT
    p.player_id,
    p.username,
    p.real_name,
    p.nationality,
    g.name                                          AS game,
    t.name                                          AS current_team,
    COUNT(DISTINCT pms.match_id)                    AS matches_played,
    SUM(pms.kills)                                  AS total_kills,
    SUM(pms.deaths)                                 AS total_deaths,
    SUM(pms.assists)                                AS total_assists,
    ROUND(
        SUM(pms.kills) / NULLIF(SUM(pms.deaths), 0)
    , 2)                                            AS kd_ratio
FROM player p
JOIN game   g  ON g.game_id   = p.game_id
JOIN roster_membership rm ON rm.player_id = p.player_id
                          AND rm.left_at  IS NULL
JOIN team   t  ON t.team_id   = rm.team_id
LEFT JOIN player_match_stats pms ON pms.player_id = p.player_id
GROUP BY
    p.player_id, p.username, p.real_name,
    p.nationality, g.name, t.name;


CREATE OR REPLACE VIEW v_team_winrate AS
SELECT
    t.team_id,
    t.name                                          AS team,
    t.country,
    g.name                                          AS game,
    COUNT(m.match_id)                               AS total_matches,
    SUM(
        CASE
            WHEN m.team_a_id = t.team_id AND m.score_a > m.score_b THEN 1
            WHEN m.team_b_id = t.team_id AND m.score_b > m.score_a THEN 1
            ELSE 0
        END
    )                                               AS wins,
    SUM(
        CASE
            WHEN m.team_a_id = t.team_id AND m.score_a < m.score_b THEN 1
            WHEN m.team_b_id = t.team_id AND m.score_b < m.score_a THEN 1
            ELSE 0
        END
    )                                               AS losses,
    SUM(
        CASE WHEN m.score_a = m.score_b THEN 1 ELSE 0 END
    )                                               AS draws,
    ROUND(
        100.0 * SUM(
            CASE
                WHEN m.team_a_id = t.team_id AND m.score_a > m.score_b THEN 1
                WHEN m.team_b_id = t.team_id AND m.score_b > m.score_a THEN 1
                ELSE 0
            END
        ) / NULLIF(COUNT(m.match_id), 0)
    , 1)                                            AS win_pct
FROM team t
JOIN game   g ON g.game_id = t.game_id
JOIN `match` m ON (m.team_a_id = t.team_id
                OR m.team_b_id = t.team_id)
              AND m.status = 'completed'
GROUP BY t.team_id, t.name, t.country, g.name;


CREATE OR REPLACE VIEW v_prize_distribution AS
SELECT
    tn.name                                     AS tournament,
    tn.status                                   AS tournament_status,
    g.name                                      AS game,
    pr.position,
    pr.amount,
    pr.currency,
    CASE WHEN t.name IS NULL
         THEN 'Not yet awarded'
         ELSE t.name
    END                                         AS awarded_to,
    CASE
        WHEN pr.awarded_to_team_id IS NOT NULL THEN 'Awarded'
        ELSE 'Pending'
    END                                         AS award_status
FROM prize pr
JOIN tournament tn ON tn.tournament_id     = pr.tournament_id
JOIN game       g  ON g.game_id            = tn.game_id
LEFT JOIN team  t  ON t.team_id            = pr.awarded_to_team_id
ORDER BY tn.name, pr.position;


CREATE OR REPLACE VIEW v_active_sponsorships AS
SELECT
    sp.name                                     AS sponsor,
    sp.industry,
    tn.name                                     AS tournament,
    tn.status                                   AS tournament_status,
    g.name                                      AS game,
    ts.tier,
    ts.contract_value,
    tn.start_date,
    tn.end_date
FROM tournament_sponsorship ts
JOIN sponsor    sp ON sp.sponsor_id    = ts.sponsor_id
JOIN tournament tn ON tn.tournament_id = ts.tournament_id
JOIN game       g  ON g.game_id        = tn.game_id
WHERE tn.status IN ('upcoming', 'ongoing')
ORDER BY tn.start_date, ts.tier;


CREATE OR REPLACE VIEW v_upcoming_matches AS
SELECT
    m.match_id,
    tn.name                                     AS tournament,
    s.name                                      AS stage,
    t_a.name                                    AS team_a,
    t_b.name                                    AS team_b,
    m.best_of,
    m.scheduled_at,
    CASE WHEN v.name IS NULL THEN 'Online' ELSE v.name END  AS venue,
    DATEDIFF(m.scheduled_at, CURRENT_DATE)      AS days_until_match
FROM `match` m
JOIN stage      s   ON s.stage_id       = m.stage_id
JOIN tournament tn  ON tn.tournament_id = s.tournament_id
JOIN team       t_a ON t_a.team_id      = m.team_a_id
JOIN team       t_b ON t_b.team_id      = m.team_b_id
LEFT JOIN venue v   ON v.venue_id       = m.venue_id
WHERE m.status = 'scheduled'
ORDER BY m.scheduled_at;

CREATE OR REPLACE VIEW v_player_transfer_history AS
SELECT
    p.player_id,
    p.username,
    p.real_name,
    g.name                                          AS game,
    t.name                                          AS team_name,
    t.country                                       AS team_country,
    rm.role,
    rm.joined_at,
    rm.left_at,
    CASE WHEN rm.left_at IS NULL
         THEN 'Current'
         ELSE 'Former'
    END                                             AS membership_status,
    CASE WHEN rm.left_at IS NULL
         THEN DATEDIFF(CURRENT_DATE, rm.joined_at)
         ELSE DATEDIFF(rm.left_at,  rm.joined_at)
    END                                             AS days_on_team
FROM roster_membership rm
JOIN player p ON p.player_id = rm.player_id
JOIN team   t ON t.team_id   = rm.team_id
JOIN game   g ON g.game_id   = t.game_id
ORDER BY p.username, rm.joined_at;
 
 
CREATE OR REPLACE VIEW v_sanction_report AS
SELECT
    s.sanction_id,
    s.sanction_type,
    CASE WHEN s.team_id IS NOT NULL
         THEN 'Team'
         ELSE 'Player'
    END                                             AS target_type,
    CASE WHEN s.team_id IS NOT NULL
         THEN t.name
         ELSE p.username
    END                                             AS target_name,
    s.reason,
    s.issued_at,
    s.expires_at,
    s.amount,
    CASE WHEN s.sanction_type = 'ban'
              AND s.expires_at IS NOT NULL
              AND s.expires_at < CURRENT_TIMESTAMP
         THEN 'Expired'
         WHEN s.sanction_type = 'ban'
              AND s.expires_at IS NULL
         THEN 'Permanent'
         WHEN s.sanction_type = 'ban'
         THEN 'Active'
         ELSE 'Fine'
    END                                             AS sanction_status
FROM sanction s
LEFT JOIN team   t ON t.team_id   = s.team_id
LEFT JOIN player p ON p.player_id = s.player_id
ORDER BY s.issued_at DESC;
 
 
CREATE OR REPLACE VIEW v_coach_team_overview AS
SELECT
    c.coach_id,
    c.real_name                                     AS coach_name,
    c.username                                      AS coach_handle,
    c.nationality,
    c.license_number,
    t.name                                          AS team_name,
    t.country                                       AS team_country,
    g.name                                          AS game,
    COUNT(rm.membership_id)                         AS active_roster_size
FROM coach c
JOIN team   t  ON t.coach_id = c.coach_id
JOIN game   g  ON g.game_id  = t.game_id
LEFT JOIN roster_membership rm ON rm.team_id  = t.team_id
                               AND rm.left_at IS NULL
GROUP BY
    c.coach_id, c.real_name, c.username,
    c.nationality, c.license_number,
    t.name, t.country, g.name
ORDER BY g.name, t.name;


SHOW FULL TABLES WHERE Table_type = 'VIEW';
