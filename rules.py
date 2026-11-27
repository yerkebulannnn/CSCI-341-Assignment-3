"""Application-level checks (Part 1). Used by the web app; each takes an open SQLAlchemy connection."""
from sqlalchemy import text


class RuleError(Exception):
    """A business rule was violated; the change must be rejected."""


def check_self_review(conn, paper_id, reviewer_id):
    """Required check 1a: a reviewer must not be an author of the paper they review."""
    if conn.execute(text("SELECT 1 FROM paper_author WHERE paper_id=:p AND author_id=:r"),
                    {"p": paper_id, "r": reviewer_id}).first():
        raise RuleError(f"Self-review: user {reviewer_id} is an author of paper {paper_id}.")


def check_authors_not_reviewers(conn, paper_id):
    """Required check 1b: when authors change, no (new) author may already have reviewed the paper."""
    row = conn.execute(text(
        "SELECT pa.author_id FROM paper_author pa JOIN review r "
        "ON r.paper_id=pa.paper_id AND r.reviewer_id=pa.author_id WHERE pa.paper_id=:p"),
        {"p": paper_id}).first()
    if row:
        raise RuleError(f"User {row[0]} cannot be an author of paper {paper_id}: they already reviewed it.")


def check_paper_session(conn, track_id, status, session_id):
    """Required check 2: a scheduled paper is accepted and its track/session share a conference."""
    if session_id is None:
        return
    if status != "accepted":
        raise RuleError("Only accepted papers can be assigned to a session (status is '%s')." % status)
    r = conn.execute(text(
        "SELECT (SELECT conference_id FROM track WHERE track_id=:t) AS tc, "
        "       (SELECT conference_id FROM conference_session WHERE session_id=:s) AS sc"),
        {"t": track_id, "s": session_id}).first()
    if r.tc is None or r.sc is None or r.tc != r.sc:
        raise RuleError("The paper's track and the session belong to different conferences.")


def check_session_conference(conn, session_id, new_conference_id):
    """Required check 2 (session side): changing a session's conference must not strand scheduled papers."""
    bad = conn.execute(text(
        "SELECT p.paper_id FROM paper p JOIN track t ON t.track_id=p.track_id "
        "WHERE p.session_id=:s AND t.conference_id<>:c"),
        {"s": session_id, "c": new_conference_id}).first()
    if bad:
        raise RuleError(f"Paper {bad[0]} is scheduled in this session and belongs to another conference.")


# ---- optional rules that the web app also enforces ----
def check_reviewer_in_pool(conn, paper_id, reviewer_id):
    if not conn.execute(text(
        "SELECT 1 FROM paper p JOIN track t ON t.track_id=p.track_id "
        "JOIN conference_reviewer cr ON cr.conference_id=t.conference_id AND cr.reviewer_id=:r "
        "WHERE p.paper_id=:p"), {"p": paper_id, "r": reviewer_id}).first():
        raise RuleError("Reviewer is not in the reviewer pool of the paper's conference.")


def check_chair_in_pool(conn, conference_id, chair_id):
    if not conn.execute(text("SELECT 1 FROM conference_reviewer WHERE conference_id=:c AND reviewer_id=:r"),
                        {"c": conference_id, "r": chair_id}).first():
        raise RuleError("Session chair is not in the conference's reviewer pool.")
