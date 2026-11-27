"""CSCI 341 Assignment 3 - Part 3: Flask admin app (CRUD for users, papers, reviews, sessions)."""
import os, datetime, functools
from flask import Flask, request, redirect, flash, render_template_string
from sqlalchemy import create_engine, text
from sqlalchemy.exc import SQLAlchemyError
from rules import (RuleError, check_self_review, check_authors_not_reviewers, check_paper_session,
                   check_session_conference, check_reviewer_in_pool, check_chair_in_pool)

app = Flask(__name__)
app.secret_key = os.environ.get("SECRET_KEY", "dev-secret")
URL = os.environ.get("DATABASE_URL", "postgresql+psycopg2://postgres:postgres@localhost:5432/confdb")

if URL.startswith("postgres://"):
    URL = URL.replace("postgres://", "postgresql+psycopg2://", 1)
elif URL.startswith("postgresql://"):
    URL = URL.replace("postgresql://", "postgresql+psycopg2://", 1)
engine = create_engine(URL, pool_pre_ping=True)

BASE = """<!doctype html><meta charset=utf-8><title>Conference DB</title>
<style>body{font-family:sans-serif;max-width:1050px;margin:1em auto;padding:0 1em}table{border-collapse:collapse}
td,th{border:1px solid #ccc;padding:4px 8px;vertical-align:top}.error{color:#b00;font-weight:bold}.ok{color:#070}
label{display:block;margin:6px 0}form.i{display:inline}</style>
<nav><a href="/">Home</a> | <a href="/users">Users</a> | <a href="/papers">Papers</a> |
<a href="/reviews">Reviews</a> | <a href="/sessions">Sessions</a></nav>
{% for c,m in get_flashed_messages(with_categories=true) %}<p class="{{c}}">{{m}}</p>{% endfor %}
@@BODY@@"""


def page(body, **ctx):
    return render_template_string(BASE.replace("@@BODY@@", body), **ctx)


def rows(conn, sql, **p):
    return conn.execute(text(sql), p).mappings().all()


def safe(fn):
    """Report rule violations / DB errors clearly; the transaction (engine.begin) is rolled back."""
    @functools.wraps(fn)
    def w(*a, **k):
        try:
            return fn(*a, **k)
        except RuleError as e:
            flash("REJECTED (business rule): " + str(e), "error")
        except SQLAlchemyError as e:
            flash("REJECTED (database): " + str(getattr(e, "orig", e)).split("\n")[0], "error")
        except (ValueError, KeyError) as e:
            flash("Invalid input: " + str(e), "error")
        return redirect(request.referrer or "/")
    return w


def labels(s):
    return sorted({x.strip() for x in (s or "").split(",") if x.strip()})


def nz(v):
    v = (v or "").strip()
    return v or None


def need_one(res, what):
    if res.rowcount == 0:
        raise RuleError(f"{what} not found.")


@app.route("/")
def index():
    with engine.connect() as c:
        n = {t: c.execute(text(f"SELECT count(*) FROM {t}")).scalar()
             for t in ["app_user", "paper", "review", "conference_session", "conference"]}
    return page("<h2>Research Conference Management</h2><ul>{% for k,v in n.items() %}<li>{{k}}: {{v}}</li>{% endfor %}</ul>"
                "<p>Conferences, tracks, pools, hosts and labels are read-only seed data.</p>", n=n)


# ============================== USERS ==============================
@app.route("/users")
def users():
    with engine.connect() as c:
        r = rows(c, """SELECT u.*, a.author_id IS NOT NULL AS is_author, r.reviewer_id IS NOT NULL AS is_reviewer
                       FROM app_user u LEFT JOIN author a ON a.author_id=u.user_id
                       LEFT JOIN reviewer r ON r.reviewer_id=u.user_id ORDER BY user_id""")
    return page("""<h2>Users</h2><a href="/users/new">+ New user</a><table>
<tr><th>ID<th>Name<th>Email<th>Phone<th>Roles<th>Actions</tr>
{% for u in r %}<tr><td>{{u.user_id}}<td>{{u.given_name}} {{u.surname}}<td>{{u.email}}<td>{{u.phone_number or ''}}
<td>{{'author ' if u.is_author}}{{'reviewer' if u.is_reviewer}}
<td><a href="/users/{{u.user_id}}/edit">edit</a>
<form class=i method=post action="/users/{{u.user_id}}/delete"><button>delete</button></form></tr>{% endfor %}</table>""", r=r)


USER_FORM = """<h2>{{'Edit' if u.user_id else 'New'}} user</h2><form method=post>
<label>Given name <input name=given_name value="{{u.given_name or ''}}" required></label>
<label>Surname <input name=surname value="{{u.surname or ''}}" required></label>
<label>Email <input name=email type=email value="{{u.email or ''}}" required></label>
<label>Affiliation <input name=affiliation value="{{u.affiliation or ''}}"></label>
<label>Country <input name=country value="{{u.country or ''}}"></label>
<label>Phone <input name=phone_number value="{{u.phone_number or ''}}"></label>
<fieldset><legend><label><input type=checkbox name=is_author {{'checked' if u.is_author}}> Author profile</label></legend>
<label>ORCID <input name=orcid value="{{u.orcid or ''}}"></label>
<label>Research areas (comma-separated) <input name=areas size=50 value="{{u.areas or ''}}"></label></fieldset>
<fieldset><legend><label><input type=checkbox name=is_reviewer {{'checked' if u.is_reviewer}}> Reviewer profile</label></legend>
<label>Years of experience <input name=years type=number min=0 value="{{u.years if u.years is not none else 0}}"></label>
<label>Expertise (comma-separated) <input name=expertise size=50 value="{{u.expertise or ''}}"></label></fieldset>
<button>Save</button></form>"""


@app.route("/users/new", methods=["GET", "POST"])
@app.route("/users/<int:uid>/edit", methods=["GET", "POST"])
@safe
def user_form(uid=None):
    if request.method == "GET":
        u = {}
        if uid:
            with engine.connect() as c:
                r = rows(c, """SELECT u.*, a.author_id IS NOT NULL AS is_author, a.orcid, r.reviewer_id IS NOT NULL AS is_reviewer,
                  r.years_experience AS years,
                  (SELECT string_agg(area_label, ', ') FROM author_research_area WHERE author_id=u.user_id) AS areas,
                  (SELECT string_agg(area_label, ', ') FROM reviewer_expertise WHERE reviewer_id=u.user_id) AS expertise
                  FROM app_user u LEFT JOIN author a ON a.author_id=u.user_id
                  LEFT JOIN reviewer r ON r.reviewer_id=u.user_id WHERE u.user_id=:i""", i=uid)
            if not r:
                raise RuleError("User not found.")
            u = dict(r[0])
        return page(USER_FORM, u=u)
    f = request.form
    if not (f.get("is_author") or f.get("is_reviewer")):
        raise RuleError("A user must have an author profile, a reviewer profile, or both.")
    v = dict(g=f["given_name"].strip(), s=f["surname"].strip(), e=f["email"].strip(), a=nz(f.get("affiliation")),
             c=nz(f.get("country")), p=nz(f.get("phone_number")))
    with engine.begin() as c:
        if uid is None:
            uid = c.execute(text("""INSERT INTO app_user(given_name,surname,email,affiliation,country,phone_number)
                VALUES(:g,:s,:e,:a,:c,:p) RETURNING user_id"""), v).scalar()
        else:
            need_one(c.execute(text("""UPDATE app_user SET given_name=:g,surname=:s,email=:e,affiliation=:a,country=:c,
                phone_number=:p WHERE user_id=:u"""), {**v, "u": uid}), "User")
        if f.get("is_author"):
            c.execute(text("""INSERT INTO author(author_id,orcid) VALUES(:u,:o)
                ON CONFLICT (author_id) DO UPDATE SET orcid=EXCLUDED.orcid"""), {"u": uid, "o": nz(f.get("orcid"))})
            c.execute(text("DELETE FROM author_research_area WHERE author_id=:u"), {"u": uid})
            for a in labels(f.get("areas")):
                c.execute(text("INSERT INTO author_research_area VALUES(:u,:a)"), {"u": uid, "a": a})
        else:
            c.execute(text("DELETE FROM author WHERE author_id=:u"), {"u": uid})      # RESTRICT if they authored papers
        if f.get("is_reviewer"):
            c.execute(text("""INSERT INTO reviewer(reviewer_id,years_experience) VALUES(:u,:y)
                ON CONFLICT (reviewer_id) DO UPDATE SET years_experience=EXCLUDED.years_experience"""),
                      {"u": uid, "y": int(f.get("years") or 0)})
            c.execute(text("DELETE FROM reviewer_expertise WHERE reviewer_id=:u"), {"u": uid})
            for a in labels(f.get("expertise")):
                c.execute(text("INSERT INTO reviewer_expertise VALUES(:u,:a)"), {"u": uid, "a": a})
        else:
            c.execute(text("DELETE FROM reviewer WHERE reviewer_id=:u"), {"u": uid})  # RESTRICT if reviews/chair/coordinator
    flash("User saved.", "ok")
    return redirect("/users")


@app.route("/users/<int:uid>/delete", methods=["POST"])
@safe
def user_delete(uid):
    with engine.begin() as c:
        need_one(c.execute(text("DELETE FROM app_user WHERE user_id=:u"), {"u": uid}), "User")
    flash(f"User {uid} deleted.", "ok")
    return redirect("/users")


# ============================== PAPERS ==============================
@app.route("/papers")
def papers():
    with engine.connect() as c:
        r = rows(c, """SELECT p.paper_id, p.title, p.status, p.session_id, c.acronym, t.name AS track,
          (SELECT max(version_no) FROM paper_version v WHERE v.paper_id=p.paper_id) AS cur_version
          FROM paper p JOIN track t USING(track_id) JOIN conference c USING(conference_id) ORDER BY paper_id""")
    return page("""<h2>Papers</h2><a href="/papers/new">+ New paper</a><table>
<tr><th>ID<th>Title<th>Status<th>Conference / track<th>Session<th>Current version<th>Actions</tr>
{% for p in r %}<tr><td>{{p.paper_id}}<td><a href="/papers/{{p.paper_id}}">{{p.title}}</a><td>{{p.status}}
<td>{{p.acronym}} / {{p.track}}<td>{{p.session_id or ''}}<td>{{p.cur_version}}
<td><a href="/papers/{{p.paper_id}}/edit">edit</a>
<form class=i method=post action="/papers/{{p.paper_id}}/delete"><button>delete</button></form></tr>{% endfor %}</table>""", r=r)


@app.route("/papers/<int:pid>")
def paper_detail(pid):
    with engine.connect() as c:
        p = rows(c, "SELECT p.*, t.name AS track, t.conference_id FROM paper p JOIN track t USING(track_id) WHERE paper_id=:p", p=pid)
        if not p:
            flash("Paper not found.", "error"); return redirect("/papers")
        au = rows(c, """SELECT pa.*, u.given_name||' '||u.surname AS name FROM paper_author pa
                        JOIN app_user u ON u.user_id=pa.author_id WHERE paper_id=:p ORDER BY author_position""", p=pid)
        kw = [r["keyword"] for r in rows(c, "SELECT keyword FROM paper_keyword WHERE paper_id=:p ORDER BY 1", p=pid)]
        vs = rows(c, "SELECT * FROM paper_version WHERE paper_id=:p ORDER BY version_no DESC", p=pid)
        rv = rows(c, "SELECT review_id, reviewer_id, overall_score, recommendation FROM review WHERE paper_id=:p", p=pid)
    return page("""<h2>Paper {{p.paper_id}}: {{p.title}}</h2>
<p>Status: <b>{{p.status}}</b> | Track: {{p.track}} | Session: {{p.session_id or '-'}} | Submitted {{p.submission_date}}</p>
<p>{{p.abstract}}</p><p>Keywords: {{kw|join(', ')}}</p>
<p>Authors: {% for a in au %}{{a.author_position}}. {{a.name}}{{' (corresponding)' if a.is_corresponding}}{{'; ' if not loop.last}}{% endfor %}</p>
<p><a href="/papers/{{p.paper_id}}/edit">Edit paper</a></p>
<h3>Versions (highest number = current)</h3><table><tr><th>No<th>File location<th>Uploaded<th>Note<th>Actions</tr>
{% for v in vs %}<tr><form method=post action="/papers/{{p.paper_id}}/versions/{{v.version_no}}/edit"><td>{{v.version_no}}
<td><input name=file_location value="{{v.file_location}}" size=30><td>{{v.uploaded_at}}
<td><input name=change_note value="{{v.change_note or ''}}"><td><button>update</button>
<button formaction="/papers/{{p.paper_id}}/versions/{{v.version_no}}/delete">delete</button></form></tr>{% endfor %}</table>
<h4>Add version</h4><form method=post action="/papers/{{p.paper_id}}/versions">
<input name=version_no type=number min=1 placeholder="version no (blank = next)">
<input name=file_location placeholder="file location" required> <input name=change_note placeholder="note"> <button>Add</button></form>
<h3>Reviews</h3><ul>{% for r in rv %}<li><a href="/reviews/{{r.review_id}}/edit">Review {{r.review_id}}</a> by {{r.reviewer_id}}: {{r.overall_score}}, {{r.recommendation}}</li>{% endfor %}</ul>""",
                p=p[0], au=au, kw=kw, vs=vs, rv=rv)


PAPER_FORM = """<h2>{{'Edit' if p.paper_id else 'New'}} paper</h2><form method=post>
<label>Title <input name=title size=60 value="{{p.title or ''}}" required></label>
<label>Abstract <textarea name=abstract rows=4 cols=60 required>{{p.abstract or ''}}</textarea></label>
<label>Submission date <input type=date name=submission_date value="{{p.submission_date or today}}" required></label>
<label>Track <select name=track_id>{% for t in tracks %}<option value={{t.track_id}} {{'selected' if t.track_id==p.track_id}}>{{t.acronym}} / {{t.name}}</option>{% endfor %}</select></label>
<label>Status <select name=status>{% for s in ['submitted','under review','accepted','rejected','withdrawn'] %}<option {{'selected' if s==p.status}}>{{s}}</option>{% endfor %}</select></label>
<label>Session <select name=session_id><option value="">(none)</option>{% for s in sessions %}<option value={{s.session_id}} {{'selected' if s.session_id==p.session_id}}>{{s.session_id}}: {{s.acronym}} - {{s.title}}</option>{% endfor %}</select></label>
<label>Keywords (comma-separated) <input name=keywords size=50 value="{{kw}}"></label>
<fieldset><legend>Authors in order (choose one corresponding)</legend>
{% for i in range(5) %}<label>{{i+1}}. <select name=author_id><option value="">--</option>{% for a in authors %}<option value={{a.user_id}} {{'selected' if slots[i]==a.user_id}}>{{a.name}}</option>{% endfor %}</select>
<input type=radio name=corresponding value={{i}} {{'checked' if corr==i}}> corresponding</label>{% endfor %}</fieldset>
{% if not p.paper_id %}<label>First version file location <input name=file_location required></label>{% endif %}
<button>Save</button></form>"""


@app.route("/papers/new", methods=["GET", "POST"])
@app.route("/papers/<int:pid>/edit", methods=["GET", "POST"])
@safe
def paper_form(pid=None):
    if request.method == "GET":
        with engine.connect() as c:
            tracks = rows(c, "SELECT t.track_id, t.name, c.acronym FROM track t JOIN conference c USING(conference_id) ORDER BY 1")
            sessions = rows(c, "SELECT s.session_id, s.title, c.acronym FROM conference_session s JOIN conference c USING(conference_id) ORDER BY 1")
            authors = rows(c, "SELECT u.user_id, u.given_name||' '||u.surname AS name FROM author a JOIN app_user u ON u.user_id=a.author_id ORDER BY 1")
            p, slots, corr, kw = {}, [None] * 5, 0, ""
            if pid:
                r = rows(c, "SELECT * FROM paper WHERE paper_id=:p", p=pid)
                if not r:
                    raise RuleError("Paper not found.")
                p = dict(r[0])
                for i, a in enumerate(rows(c, "SELECT * FROM paper_author WHERE paper_id=:p ORDER BY author_position", p=pid)[:5]):
                    slots[i] = a["author_id"]
                    if a["is_corresponding"]:
                        corr = i
                kw = ", ".join(x["keyword"] for x in rows(c, "SELECT keyword FROM paper_keyword WHERE paper_id=:p ORDER BY 1", p=pid))
        return page(PAPER_FORM, p=p, tracks=tracks, sessions=sessions, authors=authors, slots=slots, corr=corr, kw=kw,
                    today=datetime.date.today())
    f = request.form
    track_id, status = int(f["track_id"]), f["status"]
    session_id = int(f["session_id"]) if f.get("session_id") else None
    slots = f.getlist("author_id")
    corr = int(f.get("corresponding", -1))
    chosen = [(i, int(a)) for i, a in enumerate(slots) if a]
    if not chosen:
        raise RuleError("A paper needs at least one author.")
    if len({a for _, a in chosen}) != len(chosen):
        raise RuleError("The same author is listed twice.")
    if corr not in [i for i, _ in chosen]:
        raise RuleError("Exactly one listed author must be the corresponding author.")
    with engine.begin() as c:
        check_paper_session(c, track_id, status, session_id)                 # required check 2
        v = dict(t=track_id, ti=f["title"].strip(), ab=f["abstract"].strip(), d=f["submission_date"], st=status, s=session_id)
        if pid is None:
            pid = c.execute(text("""INSERT INTO paper(track_id,title,abstract,submission_date,status,session_id)
                VALUES(:t,:ti,:ab,:d,:st,:s) RETURNING paper_id"""), v).scalar()
            c.execute(text("INSERT INTO paper_version(paper_id,version_no,file_location) VALUES(:p,1,:f)"),
                      {"p": pid, "f": f["file_location"].strip()})
        else:
            need_one(c.execute(text("""UPDATE paper SET track_id=:t,title=:ti,abstract=:ab,submission_date=:d,status=:st,
                session_id=:s WHERE paper_id=:p"""), {**v, "p": pid}), "Paper")
        c.execute(text("DELETE FROM paper_author WHERE paper_id=:p"), {"p": pid})
        for pos, (i, a) in enumerate(chosen, 1):
            c.execute(text("INSERT INTO paper_author VALUES(:p,:a,:pos,:c)"), {"p": pid, "a": a, "pos": pos, "c": i == corr})
        check_authors_not_reviewers(c, pid)                                  # required check 1 (author side)
        c.execute(text("DELETE FROM paper_keyword WHERE paper_id=:p"), {"p": pid})
        for k in labels(f.get("keywords")):
            c.execute(text("INSERT INTO paper_keyword VALUES(:p,:k)"), {"p": pid, "k": k})
    flash("Paper saved.", "ok")
    return redirect(f"/papers/{pid}")


@app.route("/papers/<int:pid>/delete", methods=["POST"])
@safe
def paper_delete(pid):
    with engine.begin() as c:   # versions, authors, keywords and reviews go via ON DELETE CASCADE
        need_one(c.execute(text("DELETE FROM paper WHERE paper_id=:p"), {"p": pid}), "Paper")
    flash(f"Paper {pid} deleted.", "ok")
    return redirect("/papers")


@app.route("/papers/<int:pid>/versions", methods=["POST"])
@safe
def version_add(pid):
    f = request.form
    with engine.begin() as c:
        n = int(f["version_no"]) if f.get("version_no") else c.execute(
            text("SELECT COALESCE(MAX(version_no),0)+1 FROM paper_version WHERE paper_id=:p"), {"p": pid}).scalar()
        c.execute(text("INSERT INTO paper_version(paper_id,version_no,file_location,change_note) VALUES(:p,:n,:f,:c)"),
                  {"p": pid, "n": n, "f": f["file_location"].strip(), "c": nz(f.get("change_note"))})
    flash(f"Version {n} added.", "ok")
    return redirect(f"/papers/{pid}")


@app.route("/papers/<int:pid>/versions/<int:n>/edit", methods=["POST"])
@safe
def version_edit(pid, n):
    with engine.begin() as c:
        need_one(c.execute(text("UPDATE paper_version SET file_location=:f, change_note=:c WHERE paper_id=:p AND version_no=:n"),
                           {"p": pid, "n": n, "f": request.form["file_location"].strip(), "c": nz(request.form.get("change_note"))}), "Version")
    flash("Version updated.", "ok")
    return redirect(f"/papers/{pid}")


@app.route("/papers/<int:pid>/versions/<int:n>/delete", methods=["POST"])
@safe
def version_delete(pid, n):
    with engine.begin() as c:
        need_one(c.execute(text("DELETE FROM paper_version WHERE paper_id=:p AND version_no=:n"), {"p": pid, "n": n}), "Version")
        if not c.execute(text("SELECT 1 FROM paper_version WHERE paper_id=:p"), {"p": pid}).first():
            raise RuleError("A paper must keep at least one version.")      # optional rule, enforced
    flash("Version deleted.", "ok")
    return redirect(f"/papers/{pid}")


# ============================== REVIEWS ==============================
@app.route("/reviews")
def reviews():
    with engine.connect() as c:
        r = rows(c, """SELECT r.*, p.title, u.given_name||' '||u.surname AS reviewer FROM review r
                       JOIN paper p USING(paper_id) JOIN app_user u ON u.user_id=r.reviewer_id ORDER BY review_id""")
    return page("""<h2>Reviews</h2><a href="/reviews/new">+ New review</a><table>
<tr><th>ID<th>Paper<th>Reviewer<th>Score<th>Rec.<th>Date<th>Actions</tr>
{% for x in r %}<tr><td>{{x.review_id}}<td>{{x.paper_id}}: {{x.title}}<td>{{x.reviewer}}<td>{{x.overall_score}}<td>{{x.recommendation}}<td>{{x.review_submission_date}}
<td><a href="/reviews/{{x.review_id}}/edit">edit</a>
<form class=i method=post action="/reviews/{{x.review_id}}/delete"><button>delete</button></form></tr>{% endfor %}</table>""", r=r)


REVIEW_FORM = """<h2>{{'Edit' if v.review_id else 'New'}} review</h2><form method=post>
<label>Paper <select name=paper_id>{% for p in papers %}<option value={{p.paper_id}} {{'selected' if p.paper_id==v.paper_id}}>{{p.paper_id}}: {{p.title}}</option>{% endfor %}</select></label>
<label>Reviewer <select name=reviewer_id>{% for r in reviewers %}<option value={{r.user_id}} {{'selected' if r.user_id==v.reviewer_id}}>{{r.name}}</option>{% endfor %}</select></label>
<label>Overall score (1-5) <input type=number name=overall_score value="{{v.overall_score or 3}}" required></label>
<label>Recommendation <select name=recommendation>{% for x in ['accept','reject'] %}<option {{'selected' if x==v.recommendation}}>{{x}}</option>{% endfor %}</select></label>
<label>Comments for authors <textarea name=comments_for_authors rows=3 cols=60 required>{{v.comments_for_authors or ''}}</textarea></label>
<label>Confidential comments <textarea name=confidential_comments rows=2 cols=60>{{v.confidential_comments or ''}}</textarea></label>
<label>Submission date <input type=date name=review_submission_date value="{{v.review_submission_date or today}}" required></label>
<button>Save</button></form>"""


@app.route("/reviews/new", methods=["GET", "POST"])
@app.route("/reviews/<int:rid>/edit", methods=["GET", "POST"])
@safe
def review_form(rid=None):
    if request.method == "GET":
        with engine.connect() as c:
            v = {}
            if rid:
                r = rows(c, "SELECT * FROM review WHERE review_id=:r", r=rid)
                if not r:
                    raise RuleError("Review not found.")
                v = dict(r[0])
            return page(REVIEW_FORM, v=v, today=datetime.date.today(),
                        papers=rows(c, "SELECT paper_id, title FROM paper ORDER BY 1"),
                        reviewers=rows(c, "SELECT u.user_id, u.given_name||' '||u.surname AS name FROM reviewer r JOIN app_user u ON u.user_id=r.reviewer_id ORDER BY 1"))
    f = request.form
    p, r = int(f["paper_id"]), int(f["reviewer_id"])
    d = dict(p=p, r=r, s=int(f["overall_score"]), rec=f["recommendation"], c=f["comments_for_authors"].strip(),
             cc=nz(f.get("confidential_comments")), d=f["review_submission_date"])
    with engine.begin() as c:
        check_self_review(c, p, r)                                           # required check 1 (review side)
        check_reviewer_in_pool(c, p, r)                                      # optional rule, enforced
        if rid is None:
            c.execute(text("""INSERT INTO review(paper_id,reviewer_id,overall_score,recommendation,comments_for_authors,
                confidential_comments,review_submission_date) VALUES(:p,:r,:s,:rec,:c,:cc,:d)"""), d)
        else:
            need_one(c.execute(text("""UPDATE review SET paper_id=:p,reviewer_id=:r,overall_score=:s,recommendation=:rec,
                comments_for_authors=:c,confidential_comments=:cc,review_submission_date=:d WHERE review_id=:i"""), {**d, "i": rid}), "Review")
    flash("Review saved.", "ok")
    return redirect("/reviews")


@app.route("/reviews/<int:rid>/delete", methods=["POST"])
@safe
def review_delete(rid):
    with engine.begin() as c:
        need_one(c.execute(text("DELETE FROM review WHERE review_id=:r"), {"r": rid}), "Review")
    flash(f"Review {rid} deleted.", "ok")
    return redirect("/reviews")


# ============================== SESSIONS ==============================
@app.route("/sessions")
def sessions():
    with engine.connect() as c:
        r = rows(c, """SELECT s.*, c.acronym, u.given_name||' '||u.surname AS chair,
              (SELECT count(*) FROM paper p WHERE p.session_id=s.session_id) AS papers
              FROM conference_session s JOIN conference c USING(conference_id) JOIN app_user u ON u.user_id=s.chair_id ORDER BY session_id""")
    return page("""<h2>Sessions</h2><a href="/sessions/new">+ New session</a><table>
<tr><th>ID<th>Conf.<th>Title<th>Date<th>Time<th>Room<th>Chair<th>Papers<th>Actions</tr>
{% for s in r %}<tr><td>{{s.session_id}}<td>{{s.acronym}}<td>{{s.title}}<td>{{s.session_date}}<td>{{s.start_time}}-{{s.end_time}}
<td>{{s.room_label}}<td>{{s.chair}}<td>{{s.papers}}<td><a href="/sessions/{{s.session_id}}/edit">edit</a>
<form class=i method=post action="/sessions/{{s.session_id}}/delete"><button>delete</button></form></tr>{% endfor %}</table>""", r=r)


SESSION_FORM = """<h2>{{'Edit' if v.session_id else 'New'}} session</h2><form method=post>
<label>Conference <select name=conference_id>{% for c in confs %}<option value={{c.conference_id}} {{'selected' if c.conference_id==v.conference_id}}>{{c.acronym}}</option>{% endfor %}</select></label>
<label>Title <input name=title value="{{v.title or ''}}" required></label>
<label>Date <input type=date name=session_date value="{{v.session_date or ''}}" required></label>
<label>Start <input type=time name=start_time value="{{v.start_time or ''}}" required></label>
<label>End <input type=time name=end_time value="{{v.end_time or ''}}" required></label>
<label>Room <input name=room_label value="{{v.room_label or ''}}" required></label>
<label>Chair <select name=chair_id>{% for r in reviewers %}<option value={{r.user_id}} {{'selected' if r.user_id==v.chair_id}}>{{r.name}}</option>{% endfor %}</select></label>
<button>Save</button></form>"""


@app.route("/sessions/new", methods=["GET", "POST"])
@app.route("/sessions/<int:sid>/edit", methods=["GET", "POST"])
@safe
def session_form(sid=None):
    if request.method == "GET":
        with engine.connect() as c:
            v = {}
            if sid:
                r = rows(c, "SELECT * FROM conference_session WHERE session_id=:s", s=sid)
                if not r:
                    raise RuleError("Session not found.")
                v = dict(r[0])
            return page(SESSION_FORM, v=v, confs=rows(c, "SELECT conference_id, acronym FROM conference ORDER BY 1"),
                        reviewers=rows(c, "SELECT u.user_id, u.given_name||' '||u.surname AS name FROM reviewer r JOIN app_user u ON u.user_id=r.reviewer_id ORDER BY 1"))
    f = request.form
    d = dict(c=int(f["conference_id"]), t=f["title"].strip(), d=f["session_date"], st=f["start_time"],
             en=f["end_time"], r=f["room_label"].strip(), ch=int(f["chair_id"]))
    with engine.begin() as c:
        check_chair_in_pool(c, d["c"], d["ch"])                              # optional rule, enforced
        if sid is None:
            c.execute(text("""INSERT INTO conference_session(conference_id,title,session_date,start_time,end_time,room_label,chair_id)
                VALUES(:c,:t,:d,:st,:en,:r,:ch)"""), d)
        else:
            check_session_conference(c, sid, d["c"])                          # required check 2 (session side)
            need_one(c.execute(text("""UPDATE conference_session SET conference_id=:c,title=:t,session_date=:d,start_time=:st,
                end_time=:en,room_label=:r,chair_id=:ch WHERE session_id=:s"""), {**d, "s": sid}), "Session")
    flash("Session saved.", "ok")
    return redirect("/sessions")


@app.route("/sessions/<int:sid>/delete", methods=["POST"])
@safe
def session_delete(sid):
    with engine.begin() as c:   # papers.session_id is ON DELETE SET NULL -> papers become unscheduled
        need_one(c.execute(text("DELETE FROM conference_session WHERE session_id=:s"), {"s": sid}), "Session")
    flash(f"Session {sid} deleted (its papers are now unscheduled).", "ok")
    return redirect("/sessions")


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=int(os.environ.get("PORT", 5000)))
