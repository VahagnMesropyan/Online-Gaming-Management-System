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
