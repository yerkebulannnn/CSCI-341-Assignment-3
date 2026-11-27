-- CSCI 341 Assignment 3 : schema (PostgreSQL). Re-runnable: drops everything first.
DROP VIEW  IF EXISTS accepted_paper_schedule;
DROP TABLE IF EXISTS review, paper_version, paper_author, paper_keyword, paper,
  conference_session, track, conference_reviewer, conference_host, conference,
  reviewer_expertise, reviewer, author_research_area, author, app_user CASCADE;

CREATE TABLE app_user (
  user_id      SERIAL PRIMARY KEY,
  given_name   VARCHAR(60)  NOT NULL,
  surname      VARCHAR(60)  NOT NULL,
  email        VARCHAR(120) NOT NULL UNIQUE,
  affiliation  VARCHAR(150),
  country      VARCHAR(60),
  phone_number VARCHAR(25)
);
CREATE TABLE author (
  author_id INT PRIMARY KEY REFERENCES app_user(user_id) ON DELETE CASCADE,
  orcid     VARCHAR(19)
);
CREATE TABLE author_research_area (
  author_id  INT NOT NULL REFERENCES author(author_id) ON DELETE CASCADE,
  area_label VARCHAR(80) NOT NULL,
  PRIMARY KEY (author_id, area_label)
);
CREATE TABLE reviewer (
  reviewer_id      INT PRIMARY KEY REFERENCES app_user(user_id) ON DELETE CASCADE,
  years_experience INT NOT NULL CHECK (years_experience >= 0)
);
CREATE TABLE reviewer_expertise (
  reviewer_id INT NOT NULL REFERENCES reviewer(reviewer_id) ON DELETE CASCADE,
  area_label  VARCHAR(80) NOT NULL,
  PRIMARY KEY (reviewer_id, area_label)
);
CREATE TABLE conference (
  conference_id       SERIAL PRIMARY KEY,
  name                VARCHAR(150) NOT NULL,
  acronym             VARCHAR(20)  NOT NULL UNIQUE,
  description         TEXT,
  city                VARCHAR(80)  NOT NULL,
  country             VARCHAR(60)  NOT NULL,
  start_date          DATE NOT NULL,
  end_date            DATE NOT NULL,
  submission_deadline DATE NOT NULL,
  review_deadline     DATE NOT NULL,
  CHECK (end_date >= start_date)
);
CREATE TABLE conference_host (
  conference_id INT NOT NULL REFERENCES conference(conference_id) ON DELETE CASCADE,
  host_name     VARCHAR(150) NOT NULL,
  PRIMARY KEY (conference_id, host_name)
);
CREATE TABLE conference_reviewer (            -- reviewer pool
  conference_id INT NOT NULL REFERENCES conference(conference_id) ON DELETE CASCADE,
  reviewer_id   INT NOT NULL REFERENCES reviewer(reviewer_id)     ON DELETE CASCADE,
  PRIMARY KEY (conference_id, reviewer_id)
);
CREATE TABLE track (
  track_id       SERIAL PRIMARY KEY,
  conference_id  INT NOT NULL REFERENCES conference(conference_id) ON DELETE CASCADE,
  name           VARCHAR(120) NOT NULL,
  description    TEXT,
  research_area  VARCHAR(80),
  coordinator_id INT NOT NULL REFERENCES reviewer(reviewer_id) ON DELETE RESTRICT
);
CREATE TABLE conference_session (
  session_id    SERIAL PRIMARY KEY,
  conference_id INT NOT NULL REFERENCES conference(conference_id) ON DELETE CASCADE,
  title         VARCHAR(150) NOT NULL,
  session_date  DATE NOT NULL,
  start_time    TIME NOT NULL,
  end_time      TIME NOT NULL,
  room_label    VARCHAR(40) NOT NULL,
  chair_id      INT NOT NULL REFERENCES reviewer(reviewer_id) ON DELETE RESTRICT,
  CHECK (end_time > start_time)
);
CREATE TABLE paper (
  paper_id        SERIAL PRIMARY KEY,
  track_id        INT NOT NULL REFERENCES track(track_id) ON DELETE RESTRICT,
  title           VARCHAR(250) NOT NULL,
  abstract        TEXT NOT NULL,
  submission_date DATE NOT NULL,
  status          VARCHAR(20) NOT NULL DEFAULT 'submitted'
                  CHECK (status IN ('submitted','under review','accepted','rejected','withdrawn')),
  session_id      INT REFERENCES conference_session(session_id) ON DELETE SET NULL  -- at most one session
);
CREATE TABLE paper_keyword (
  paper_id INT NOT NULL REFERENCES paper(paper_id) ON DELETE CASCADE,
  keyword  VARCHAR(80) NOT NULL,
  PRIMARY KEY (paper_id, keyword)
);
CREATE TABLE paper_author (
  paper_id        INT NOT NULL REFERENCES paper(paper_id)   ON DELETE CASCADE,
  author_id       INT NOT NULL REFERENCES author(author_id) ON DELETE RESTRICT,
  author_position INT NOT NULL CHECK (author_position > 0),
  is_corresponding BOOLEAN NOT NULL DEFAULT FALSE,
  PRIMARY KEY (paper_id, author_id),
  UNIQUE (paper_id, author_position)
);
-- at most one corresponding author per paper (exactly one is enforced by the application)
CREATE UNIQUE INDEX one_corresponding_per_paper ON paper_author(paper_id) WHERE is_corresponding;
CREATE TABLE paper_version (
  paper_id      INT NOT NULL REFERENCES paper(paper_id) ON DELETE CASCADE,
  version_no    INT NOT NULL CHECK (version_no > 0),
  file_location VARCHAR(300) NOT NULL,
  uploaded_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  change_note   TEXT,
  PRIMARY KEY (paper_id, version_no)
);
CREATE TABLE review (
  review_id             SERIAL PRIMARY KEY,
  paper_id              INT NOT NULL REFERENCES paper(paper_id) ON DELETE CASCADE,
  reviewer_id           INT NOT NULL REFERENCES reviewer(reviewer_id) ON DELETE RESTRICT,
  overall_score         INT NOT NULL CHECK (overall_score BETWEEN 1 AND 5),
  recommendation        VARCHAR(10) NOT NULL CHECK (recommendation IN ('accept','reject')),
  comments_for_authors  TEXT NOT NULL,
  confidential_comments TEXT,
  review_submission_date DATE NOT NULL,
  UNIQUE (paper_id, reviewer_id)
);

CREATE VIEW accepted_paper_schedule AS
SELECT p.paper_id, p.title AS paper_title,
       c.conference_id, c.acronym,
       t.name AS track_name,
       s.session_id, s.title AS session_title, s.session_date, s.start_time, s.end_time, s.room_label,
       cu.given_name || ' ' || cu.surname AS chair_name,
       au.given_name || ' ' || au.surname AS corresponding_author_name,
       au.email AS corresponding_author_email
FROM paper p
JOIN conference_session s ON s.session_id = p.session_id
JOIN conference c         ON c.conference_id = s.conference_id
JOIN track t              ON t.track_id = p.track_id
JOIN app_user cu          ON cu.user_id = s.chair_id
JOIN paper_author pa      ON pa.paper_id = p.paper_id AND pa.is_corresponding
JOIN app_user au          ON au.user_id = pa.author_id;
