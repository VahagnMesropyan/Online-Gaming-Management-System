# Online Team-Based Gaming Tournament Management System (OTGTMS)

A robust relational database design and implementation tailored for managing large-scale, high-concurrency esports tournaments. The project models player performance, roster transfers, tournament schedules, live standings, prize distributions, and regulatory sanctions across multiple competitive titles (e.g., *Counter-Strike 2*, *Dota 2*, and *Valorant*).

Built with **MySQL 8.0**, the system incorporates strict Boyce-Codd Normal Form (BCNF) normalization, event-driven data integrity via triggers and transactions, and advanced indexing for real-time leaderboard rendering.

---

## 🛠️ Tech Stack & Key Features
*   **Database Engine**: MySQL 8.0
*   **Normalization**: Fully normalized schema adhering to 3NF/BCNF (and 4NF for junction tables) to eliminate data anomalies.
*   **Programmatic Integrity**: Automated validation checks and structural constraints implemented via triggers.
*   **State Materialization**: Write-time aggregation of standings and match scores to support high-speed read requests.
*   **Analytical Reporting**: Comprehensive views employing advanced window functions (`RANK`, `LAG`, `COALESCE`, `CASE`) for player stats and career movements.
*   **Transactional Consistency**: Atomic operations guarding multi-table inserts/updates (match mapping, player transfers, sanctions).

---

## 🗂️ Relational Schema & ERD
The system is divided into three primary functional domains:
1.  **Actor Domain**: Manages Organizations, Teams, Coaches, Players, and historical Roster Memberships.
2.  **Competition Domain**: Tracks Tournaments, Stages, Matches, Maps, Registrations, and Live Standings.
3.  **Financial & Compliance Domain**: Audits Sponsors, Tournament Sponsorship contracts, Prize payouts, and regulatory Sanctions (bans/fines).

Refer to the included `ERD.png` for the full entity-relationship model details.

---

## 📋 File Directory & Setup
To deploy the database, execute the SQL scripts in the following order:
1.  **`create.sql`**: Initializes the database and defines tables, primary keys, foreign keys, check constraints, and XOR triggers.
2.  **`triggers.sql`**: Configures triggers for registration deadlines, coach validation, tournament deletion locks, and prize thresholds.
3.  **`views.sql`**: Establishes reporting views for leaderboards, player career history, transfers, and sanctions.
4.  **`functions.sql`**: Compiles deterministic helper functions for win rates, player K/D ratios, age calculations, and active rosters.
5.  **`indexes.sql`**: Adds composite, functional, and descending indexes for performance tuning.

*Optional*:
*   **`queries.sql`**: Analytical test scripts demonstrating advanced queries, CTEs, and analytics.
*   **`transactions.sql`**: Demonstrates transactional consistency and state verification logic.
*   **`security.sql`**: RBAC setup containing User Roles (`otgtms_analyst`, `otgtms_admin`, `otgtms_operator`).

---

## 🚀 Key Database Design Decisions

### 1. Boyce-Codd Normal Form (BCNF)
The schema has been meticulously designed to prevent data redundancy and anomalies:
*   **Team & Coach Isolation**: By extracting coach profiles into a dedicated `coach` table and referencing `coach_id` with a `UNIQUE` constraint in the `team` table, the system satisfies BCNF. This avoids insertion anomalies (registering a coach without a team) and deletion anomalies (losing coach details if a team is disbanded).
*   **Roster History Decomposition**: Roster movements are modeled in a dedicated `roster_membership` junction table rather than flat player tables. This isolates the `team_id -> team_name` dependency in the `team` table, preventing update anomalies when organizations rebrand.

### 2. Event-Driven Standings (Triggers)
To maintain running statistics without performing expensive, resource-heavy multi-table joins on demand, the system uses database triggers:
*   `trg_match_score_after_map_insert`: Aggregates map-level wins and automatically updates parent match scores.
*   `trg_standing_update_after_match`: Captures match completion events and increments wins, losses, draws, and points in the `standing` table in real time.

### 3. Query Performance & Indexing
To support high concurrency, a targeted indexing strategy was applied:
*   **Leaderboards**: `idx_standing_leaderboard` on `standing(tournament_id, points DESC, wins DESC)` enables instant sorted reads, completely bypassing in-memory filesorts.
*   **Case Insensitivity**: A functional index `idx_team_name_lower` on `team((LOWER(name)))` optimizes search queries and ensures case-insensitive uniqueness without full table scans.
*   **Foreign Keys**: Explicit indexes are placed on all foreign keys to avoid shared locks and deadlocks during cascading updates.
