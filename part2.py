"""CSCI 341 Assignment 3 - Part 2: SQL operations through Python + SQLAlchemy (PostgreSQL).
Usage:  DATABASE_URL=postgresql+psycopg2://user:pw@host/db python part2.py > part2_output.txt
Every mutation/demo runs inside a transaction that is ROLLED BACK, so each task sees the original seed data."""
import os, pathlib, textwrap
from sqlalchemy import create_engine, text

URL = os.environ.get("DATABASE_URL", "postgresql+psycopg2://postgres:postgres@localhost:5432/confdb")
engine = create_engine(URL)
SQLDIR = pathlib.Path(__file__).parent / "sql"
TABLES = ["app_user", "author", "author_research_area", "reviewer", "reviewer_expertise", "conference",
          "conference_host", "conference_reviewer", "track", "conference_session", "paper", "paper_keyword",
          "paper_author", "paper_version", "review"]


def show(conn, label, sql, **params):
    """Print the SQL (+ bound parameters) and its result rows / affected row count."""
    print(f"\n[{label}] SQL:\n" + textwrap.indent(textwrap.dedent(sql).strip(), "    "))
    if params:
        print("    parameters:", params)
    res = conn.execute(text(sql), params)
    if res.returns_rows:
        cols = list(res.keys()); rows = [[str(v) for v in r] for r in res.fetchall()]
        w = [max(len(c), *(len(r[i]) for r in rows)) if rows else len(c) for i, c in enumerate(cols)]
        print("    " + " | ".join(c.ljust(w[i]) for i, c in enumerate(cols)))
        print("    " + "-+-".join("-" * x for x in w))
        for r in rows:
            print("    " + " | ".join(v.ljust(w[i]) for i, v in enumerate(r)))
        print(f"    ({len(rows)} rows)")
    else:
        print(f"    -> {res.rowcount} row(s) affected")
    return res


def demo(title, fn):
    """Run fn(conn) in a transaction and roll it back afterwards (seed data untouched)."""
    print("\n" + "=" * 78 + f"\n{title}\n" + "=" * 78)
    with engine.connect() as conn:
        tx = conn.begin()
        try:
            fn(conn)
        finally:
            tx.rollback()
            print("    (transaction rolled back - seed data restored)")


def run_script(conn, path):
    conn.exec_driver_sql(path.read_text())


def task1_2():
    print("=" * 78 + "\nTASK 1: CREATE statements (executing sql/schema.sql)\n" + "=" * 78)
    with engine.begin() as conn:
        run_script(conn, SQLDIR / "schema.sql")
        for r in conn.execute(text("SELECT table_name FROM information_schema.tables "
                                   "WHERE table_schema='public' ORDER BY 1")):
            print("    created:", r[0])
        print("    CHECK/UNIQUE/FK constraints now defined:",
              conn.execute(text("SELECT count(*) FROM information_schema.table_constraints "
                                "WHERE table_schema='public'")).scalar())
    print("\n" + "=" * 78 + "\nTASK 2: INSERT statements (executing sql/seed.sql)\n" + "=" * 78)
    with engine.begin() as conn:
        run_script(conn, SQLDIR / "seed.sql")
        for t in TABLES:
            print(f"    {t:22s} {conn.execute(text(f'SELECT count(*) FROM {t}')).scalar()} rows")


# ------------------------------------------------------------------ 3
def t3_1(conn):
    q = "SELECT user_id, given_name, surname, email, phone_number FROM app_user WHERE email=:email"
    show(conn, "3.1 before", q, email="arman.armanov@example.com")
    show(conn, "3.1 UPDATE", "UPDATE app_user SET phone_number=:ph WHERE email=:email",
         ph="+77773414141", email="arman.armanov@example.com")
    show(conn, "3.1 after", q, email="arman.armanov@example.com")


def t3_2(conn):
    q = "SELECT conference_id, acronym, city, review_deadline FROM conference ORDER BY conference_id"
    show(conn, "3.2 before", q)
    show(conn, "3.2 UPDATE", """UPDATE conference
        SET review_deadline = review_deadline + CASE WHEN city = :city THEN :d_city ELSE :d_other END""",
         city="Astana", d_city=7, d_other=3)
    show(conn, "3.2 after", q)


# ------------------------------------------------------------------ 4
def t4_1(conn):
    email = "amina.aminova@example.com"
    ids = """SELECT p.paper_id, p.title, p.status FROM paper p
             JOIN paper_author pa ON pa.paper_id=p.paper_id AND pa.is_corresponding
             JOIN app_user u ON u.user_id=pa.author_id
             WHERE p.status='withdrawn' AND u.email=:email ORDER BY p.paper_id"""
    cnt = """SELECT (SELECT count(*) FROM paper) papers, (SELECT count(*) FROM paper_author) paper_authors,
             (SELECT count(*) FROM paper_keyword) keywords, (SELECT count(*) FROM paper_version) versions,
             (SELECT count(*) FROM review) reviews, (SELECT count(*) FROM app_user) users,
             (SELECT count(*) FROM track) tracks, (SELECT count(*) FROM conference) conferences"""
    show(conn, "4.1 target papers", ids, email=email)
    show(conn, "4.1 counts before", cnt)
    show(conn, "4.1 DELETE (children removed by ON DELETE CASCADE)", """DELETE FROM paper WHERE status='withdrawn' AND paper_id IN (
        SELECT pa.paper_id FROM paper_author pa JOIN app_user u ON u.user_id=pa.author_id
        WHERE pa.is_corresponding AND u.email=:email)""", email=email)
    show(conn, "4.1 target papers after", ids, email=email)
    show(conn, "4.1 counts after", cnt)


def t4_2(conn):
    q = """SELECT s.session_id, s.title, c.acronym, c.city,
                  (SELECT count(*) FROM paper p WHERE p.session_id=s.session_id) AS papers
           FROM conference_session s JOIN conference c USING (conference_id) ORDER BY s.session_id"""
    show(conn, "4.2 before", q)
    show(conn, "4.2 DELETE", """DELETE FROM conference_session s USING conference c
        WHERE c.conference_id = s.conference_id AND c.city = :city
          AND NOT EXISTS (SELECT 1 FROM paper p WHERE p.session_id = s.session_id)""", city="Astana")
    show(conn, "4.2 after", q)
    show(conn, "4.2 conferences kept", "SELECT count(*) AS conferences FROM conference")


# ------------------------------------------------------------------ 5-8
def t5(conn):
    show(conn, "5.1", """SELECT p.paper_id, p.title, u.given_name||' '||u.surname AS corresponding_author, u.email,
        t.name AS track_name, c.conference_id, c.acronym
        FROM paper p JOIN track t ON t.track_id=p.track_id JOIN conference c ON c.conference_id=t.conference_id
        JOIN paper_author pa ON pa.paper_id=p.paper_id AND pa.is_corresponding
        JOIN app_user u ON u.user_id=pa.author_id
        WHERE p.status='accepted' ORDER BY p.paper_id""")
    show(conn, "5.2 (phrase parameter)", """SELECT paper_id, title FROM paper
        WHERE abstract ILIKE '%' || :phrase || '%' ORDER BY paper_id""", phrase="machine learning")
    show(conn, "5.3 (paper_id=1)", """SELECT version_no, file_location, uploaded_at FROM paper_version
        WHERE paper_id=:pid ORDER BY version_no DESC""", pid=1)
    show(conn, "5.4 (conference_id=1, area=Databases, min years=3)", """
        SELECT u.user_id, u.given_name||' '||u.surname AS full_name, u.email
        FROM conference_reviewer cr JOIN reviewer r ON r.reviewer_id=cr.reviewer_id
        JOIN app_user u ON u.user_id=r.reviewer_id
        WHERE cr.conference_id=:cid AND r.years_experience>=:yrs
          AND EXISTS (SELECT 1 FROM reviewer_expertise e
                      WHERE e.reviewer_id=r.reviewer_id AND lower(e.area_label)=lower(:area))
        ORDER BY u.user_id""", cid=1, yrs=3, area="Databases")


def t6(conn):
    show(conn, "6.1", """SELECT t.track_id, t.name, t.conference_id,
        COUNT(DISTINCT p.paper_id) AS paper_count, COUNT(DISTINCT pa.author_id) AS author_count
        FROM track t LEFT JOIN paper p ON p.track_id=t.track_id
        LEFT JOIN paper_author pa ON pa.paper_id=p.paper_id
        GROUP BY t.track_id, t.name, t.conference_id ORDER BY t.track_id""")
    show(conn, "6.2", """SELECT r.reviewer_id, u.given_name||' '||u.surname AS full_name,
        COUNT(rv.review_id) AS review_count, ROUND(AVG(rv.overall_score), 2) AS avg_score
        FROM reviewer r JOIN app_user u ON u.user_id=r.reviewer_id
        LEFT JOIN review rv ON rv.reviewer_id=r.reviewer_id
        GROUP BY r.reviewer_id, u.given_name, u.surname ORDER BY r.reviewer_id""")
    show(conn, "6.3", """SELECT c.conference_id, c.acronym,
        COUNT(DISTINCT p.paper_id) AS total_papers,
        COUNT(DISTINCT p.paper_id) FILTER (WHERE p.status='accepted') AS accepted_papers,
        ROUND(AVG(rv.overall_score), 2) AS avg_overall_score
        FROM conference c LEFT JOIN track t ON t.conference_id=c.conference_id
        LEFT JOIN paper p ON p.track_id=t.track_id
        LEFT JOIN review rv ON rv.paper_id=p.paper_id
        GROUP BY c.conference_id, c.acronym ORDER BY c.conference_id""")
    show(conn, "6.4", """WITH rc AS (
          SELECT r.reviewer_id, u.given_name||' '||u.surname AS full_name, COUNT(rv.review_id) AS review_count
          FROM reviewer r JOIN app_user u ON u.user_id=r.reviewer_id
          LEFT JOIN review rv ON rv.reviewer_id=r.reviewer_id
          GROUP BY r.reviewer_id, u.given_name, u.surname)
        SELECT reviewer_id, full_name, review_count, ROUND((SELECT AVG(review_count) FROM rc), 2) AS overall_avg
        FROM rc WHERE review_count > (SELECT AVG(review_count) FROM rc)
        ORDER BY review_count DESC, reviewer_id""")


def t7(conn):
    show(conn, "7", """SELECT c.conference_id, c.acronym,
        COUNT(*) FILTER (WHERE p.status='accepted') AS accepted_count,
        COUNT(*) FILTER (WHERE p.status='rejected') AS rejected_count,
        ROUND(100.0 * COUNT(*) FILTER (WHERE p.status='accepted')
              / NULLIF(COUNT(*) FILTER (WHERE p.status IN ('accepted','rejected')), 0), 2) AS acceptance_rate_pct
        FROM conference c LEFT JOIN track t ON t.conference_id=c.conference_id
        LEFT JOIN paper p ON p.track_id=t.track_id
        GROUP BY c.conference_id, c.acronym ORDER BY c.conference_id""")


def t8(conn):
    # the view itself is created in sql/schema.sql (Task 1); show its definition and query it
    show(conn, "8 view definition", "SELECT pg_get_viewdef('accepted_paper_schedule'::regclass, true) AS definition")
    show(conn, "8 query the view", """SELECT * FROM accepted_paper_schedule
        ORDER BY conference_id, session_date, start_time, session_id, paper_id""")


if __name__ == "__main__":
    task1_2()
    demo("TASK 3.1", t3_1); demo("TASK 3.2", t3_2)
    demo("TASK 4.1", t4_1); demo("TASK 4.2", t4_2)
    demo("TASK 5 simple queries", t5); demo("TASK 6 complex queries", t6)
    demo("TASK 7 derived attribute", t7); demo("TASK 8 view", t8)
