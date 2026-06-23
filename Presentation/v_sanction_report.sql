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
 