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
