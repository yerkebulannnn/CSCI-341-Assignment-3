# CSCI 341 Assignment 3 - Research Conference & Paper Review System

## Versions
PostgreSQL 16, Python 3.12, Flask 3, SQLAlchemy 2, psycopg2-binary (see `requirements.txt`).

## Files
| File | Purpose |
|---|---|
| `sql/schema.sql` | Tables, keys, CHECKs, view `accepted_paper_schedule` (drops and recreates everything) |
| `sql/seed.sql` | Fictional seed data |
| `database_dump.sql` | `pg_dump` export of schema + seed data + view |
| `part2.py` | Part 2, tasks 1-8 (SQLAlchemy `text()` with bound parameters) |
| `part2_output.txt` | Captured output of `python part2.py` |
| `rules.py`, `app.py` | Part 3 Flask app; application checks live in `rules.py` |
| `Procfile` | `gunicorn app:app` (Render / Railway / Heroku-style hosts) |

## Restore / run
```bash
createdb confdb
export DATABASE_URL=postgresql+psycopg2://USER:PASSWORD@localhost:5432/confdb
pip install -r requirements.txt
python part2.py > part2_output.txt      # Task 1 (schema.sql) + Task 2 (seed.sql) + tasks 3-8
flask --app app run                     # web app on http://localhost:5000
# or restore only: psql confdb -f database_dump.sql
```
**Restoring the initial dataset at any time:** rerun `python part2.py` (it re-executes `schema.sql` then `seed.sql`) or `psql confdb -f sql/schema.sql -f sql/seed.sql`. Tasks 3-8 each run inside a transaction that is rolled back, so each sees the original seed data. Foreign keys are never disabled.

**Deploying:** create a free PostgreSQL (e.g. Neon/Render), load `database_dump.sql` with `psql`, deploy the repo as a web service with start command `gunicorn app:app` and env var `DATABASE_URL`.

## Schema and keys
Follows Appendix A. PKs: `app_user.user_id`; `author.author_id` and `reviewer.reviewer_id` (FK -> `app_user` CASCADE); composite PKs for label/link tables (`author_research_area`, `reviewer_expertise`, `conference_host`, `conference_reviewer`, `paper_keyword`, `paper_author(paper_id,author_id)`, `paper_version(paper_id,version_no)`); serial PKs for `conference`, `track`, `conference_session`, `paper`, `review`.
Other FKs: `track.conference_id`, `track.coordinator_id -> reviewer`, `conference_session.conference_id/chair_id`, `paper.track_id`, `paper.session_id` (NULL = unscheduled), `paper_author.author_id`, `review.paper_id/reviewer_id`.
**Delete actions:** paper -> versions, authors, keywords, reviews: CASCADE. Conference -> tracks, sessions, hosts, pool: CASCADE (users/reviewers are never deleted). `paper.track_id`, `paper_author.author_id`, `review.reviewer_id`, `track.coordinator_id`, `conference_session.chair_id`: RESTRICT. `paper.session_id`: SET NULL (deleting a session unschedules its papers).
**Constraints:** UNIQUE `email`; UNIQUE `(paper_id, author_position)`; UNIQUE `(paper_id, reviewer_id)` on review; partial unique index = at most one corresponding author per paper; CHECKs for status, score 1-5, recommendation, `author_position>0`, `version_no>0`, `years_experience>=0`, `end_date>=start_date`, `end_time>start_time`. Reviews are "completed only": all review fields except confidential comments are NOT NULL.

## Required application checks (`rules.py`, used by `app.py`)
1. **No self-review** - checked on review insert/update (`check_self_review`) and when a paper's authors change (`check_authors_not_reviewers`).
2. **Session validation** - `check_paper_session` on paper insert/update (status, track, session) requires status `accepted` and same conference for track and session; `check_session_conference` on session update rejects a conference change that would strand scheduled papers. Violations are rejected (transaction rolled back) with a message.

## Optional business rules
Enforced by the app: every user has an author or reviewer role; at least one author and exactly one corresponding author per paper (form); a paper keeps at least one version (first version created with the paper); a reviewer must be in the paper's conference pool; a session chair must be in the conference pool. Not enforced by the app (but true in the seed data and documented): coordinators belong to their conference's pool; papers' reviewers' pool membership at DB level; acceptance consistent with review outcomes.

## Design assumptions
Paper counts in 6.1/6.3 include all statuses (withdrawn too). Averages in 6.2/6.3/6.4 are rounded to 2 decimals for display only; 6.4 compares against the unrounded average. Query 5.4 matches expertise case-insensitively. Task 3.2 uses `date + integer` (PostgreSQL). Web CRUD covers users (+ author/reviewer profiles), papers (+ authors, keywords, versions), reviews, sessions; conferences, tracks, pools, hosts, labels are seed data.

## Query parameter values
5.2 phrase `machine learning`; 5.3 paper_id `1`; 5.4 conference_id `1`, area `Databases`, min years `3`; 3.1 email `arman.armanov@example.com`, phone `+77773414141`; 3.2 city `Astana` (+7 days, otherwise +3); 4.1 email `amina.aminova@example.com`; 4.2 city `Astana`.
Seed highlights: 12 users, 12 papers (all 5 statuses), 16 versions, 15 reviews; conf 3 has no papers; track 5/6 empty; reviewer 9 and 10 have no reviews; session 3 (Astana) and 5 (Berlin) are empty; paper 2 accepted without session.

## Web demos to record
Valid CRUD on each entity; **self-review rejected**: new review for paper 6 by Julia Meyer; **invalid session rejected**: edit paper 4 (under review) and set session 2, or edit paper 2 (accepted, ICDB) with session 4 (AIML).
