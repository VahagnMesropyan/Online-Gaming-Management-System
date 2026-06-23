
USE otgtms;


START TRANSACTION;

    -- record the map result
    INSERT INTO match_map
        (match_id, map_number, map_name,
         score_a, score_b, duration_minutes, winner_team_id)
    VALUES
        (21, 1, 'Ascent',  13,  9, 40, 11),
        (21, 2, 'Bind',     7, 13, 38, 12),
        (21, 3, 'Lotus',   13,  8, 42, 11);

    --  mark the match completed
    UPDATE `match`
       SET status = 'completed'
     WHERE match_id = 21;

    -- Verify state before committing
    SELECT
        m.match_id,
        m.score_a,
        m.score_b,
        m.status
    FROM `match` m
    WHERE m.match_id = 21;

COMMIT WORK;

-- Confirm the standing was updated by the trigger
SELECT
    tn.name     AS tournament,
    t.name      AS team,
    st.wins,
    st.losses,
    st.points
FROM standing st
JOIN tournament tn ON tn.tournament_id = st.tournament_id
JOIN team       t  ON t.team_id        = st.team_id
WHERE tn.tournament_id = 3
ORDER BY st.points DESC;



START TRANSACTION;

    -- Attempt to award prizes
    UPDATE prize
       SET awarded_to_team_id = 11
     WHERE tournament_id = 3
       AND position      = 1;

    UPDATE prize
       SET awarded_to_team_id = 13
     WHERE tournament_id = 3
       AND position      = 2;

    -- Check tournament status before committing -> If still ongoing, roll back

    SELECT status INTO @t_status
    FROM tournament WHERE tournament_id = 3;

ROLLBACK WORK;

-- Confirm prizes are still unawarded
SELECT
    position,
    amount,
    awarded_to_team_id
FROM prize
WHERE tournament_id = 3
ORDER BY position;


START TRANSACTION;

    UPDATE registration
       SET status = 'accepted'
     WHERE team_id       = 4
       AND tournament_id = 4;

    -- Verify the auto-created standing row
    SELECT
        tournament_id,
        team_id,
        wins, losses, draws, points
    FROM standing
    WHERE tournament_id = 4
    ORDER BY team_id;

COMMIT WORK;
