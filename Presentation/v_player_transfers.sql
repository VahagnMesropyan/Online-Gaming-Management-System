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
 
