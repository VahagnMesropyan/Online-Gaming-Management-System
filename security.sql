
USE otgtms;


-- Role 1: Read-only analyst — can only SELECT from views
CREATE ROLE IF NOT EXISTS otgtms_analyst;

-- Role 2: Tournament admin — can modify match and standing data
CREATE ROLE IF NOT EXISTS otgtms_admin;

-- Role 3: Data entry operator — can insert registrations only
CREATE ROLE IF NOT EXISTS otgtms_operator;

GRANT SELECT ON otgtms.v_team_roster_current    TO otgtms_analyst;
GRANT SELECT ON otgtms.v_tournament_standings   TO otgtms_analyst;
GRANT SELECT ON otgtms.v_match_summary          TO otgtms_analyst;
GRANT SELECT ON otgtms.v_player_career_stats    TO otgtms_analyst;
GRANT SELECT ON otgtms.v_team_winrate           TO otgtms_analyst;
GRANT SELECT ON otgtms.v_prize_distribution     TO otgtms_analyst;
GRANT SELECT ON otgtms.v_active_sponsorships    TO otgtms_analyst;
GRANT SELECT ON otgtms.v_upcoming_matches       TO otgtms_analyst;


GRANT SELECT, INSERT, UPDATE, DELETE ON otgtms.`match`    TO otgtms_admin;
GRANT SELECT, INSERT, UPDATE, DELETE ON otgtms.match_map  TO otgtms_admin;
GRANT SELECT, UPDATE                 ON otgtms.standing   TO otgtms_admin;
GRANT SELECT, UPDATE                 ON otgtms.prize      TO otgtms_admin;
GRANT SELECT                         ON otgtms.team       TO otgtms_admin;
GRANT SELECT                         ON otgtms.tournament TO otgtms_admin;
GRANT SELECT                         ON otgtms.stage      TO otgtms_admin;


GRANT SELECT, INSERT, UPDATE ON otgtms.registration TO otgtms_operator;
GRANT SELECT                 ON otgtms.team         TO otgtms_operator;
GRANT SELECT                 ON otgtms.tournament   TO otgtms_operator;




CREATE USER IF NOT EXISTS 'analyst_user'@'localhost'
    IDENTIFIED BY 'AnalystPass2024!';

CREATE USER IF NOT EXISTS 'admin_user'@'localhost'
    IDENTIFIED BY 'AdminPass2024!';

CREATE USER IF NOT EXISTS 'operator_user'@'localhost'
    IDENTIFIED BY 'OperatorPass2024!';


GRANT otgtms_analyst  TO 'analyst_user'@'localhost';
GRANT otgtms_admin    TO 'admin_user'@'localhost';
GRANT otgtms_operator TO 'operator_user'@'localhost';



REVOKE UPDATE ON otgtms.standing FROM otgtms_admin;


REVOKE SELECT ON otgtms.team FROM otgtms_operator;
GRANT SELECT ON otgtms.team TO otgtms_operator;  -- re-grant SELECT only


SHOW GRANTS FOR otgtms_analyst;
SHOW GRANTS FOR otgtms_admin;
SHOW GRANTS FOR otgtms_operator;
