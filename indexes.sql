

USE otgtms;

CREATE INDEX idx_match_stage_scheduled
    ON `match` (stage_id, scheduled_at);


CREATE INDEX idx_match_teams
    ON `match` (team_a_id, team_b_id);


CREATE INDEX idx_roster_player_left
    ON roster_membership (player_id, left_at);



CREATE INDEX idx_roster_team_joined
    ON roster_membership (team_id, joined_at);


CREATE INDEX idx_standing_leaderboard
    ON standing (tournament_id, points DESC, wins DESC);


CREATE INDEX idx_registration_tournament_status
    ON registration (tournament_id, status);

CREATE INDEX idx_team_name_lower
    ON team ((LOWER(name)));



CREATE INDEX idx_pms_player_match
    ON player_match_stats (player_id, match_id);
    
    
CREATE INDEX idx_match_status_scheduled
    ON `match` (status, scheduled_at);
 
CREATE INDEX idx_prize_tournament_team
    ON prize (tournament_id, awarded_to_team_id);
 
 
CREATE INDEX idx_sanction_team_issued
    ON sanction (team_id, issued_at);
 

EXPLAIN
SELECT match_id, scheduled_at, status
FROM `match`
WHERE stage_id = 1
ORDER BY scheduled_at;

EXPLAIN
SELECT match_id, score_a, score_b, status
FROM `match`
WHERE team_a_id = 1;


EXPLAIN
SELECT team_id, role, joined_at
FROM roster_membership
WHERE player_id = 5
  AND left_at IS NULL;


EXPLAIN
SELECT player_id, joined_at, left_at, role
FROM roster_membership
WHERE team_id = 1
ORDER BY joined_at;

EXPLAIN
SELECT team_id, points, wins, losses
FROM standing
WHERE tournament_id = 1
ORDER BY points DESC, wins DESC;

EXPLAIN
SELECT team_id, registered_at
FROM registration
WHERE tournament_id = 1
  AND status = 'accepted';


EXPLAIN
SELECT team_id, name, country
FROM team
WHERE LOWER(name) = 'yerevan phoenix';


EXPLAIN
SELECT match_id, kills, deaths, assists
FROM player_match_stats
WHERE player_id = 1;


EXPLAIN
SELECT match_id, scheduled_at, team_a_id, team_b_id
FROM `match`
WHERE status = 'scheduled'
ORDER BY scheduled_at;
 

EXPLAIN
SELECT prize_id, position, amount
FROM prize
WHERE tournament_id      = 1
  AND awarded_to_team_id = 1;
 

EXPLAIN
SELECT sanction_id, sanction_type, reason, issued_at
FROM sanction
WHERE team_id = 2
ORDER BY issued_at;
 


SHOW INDEX FROM `match`;
SHOW INDEX FROM roster_membership;
SHOW INDEX FROM standing;
SHOW INDEX FROM registration;
SHOW INDEX FROM team;
SHOW INDEX FROM player_match_stats;
