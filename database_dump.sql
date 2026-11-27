--
-- PostgreSQL database dump
--

\restrict cjaLOt7jeFQPcOY4H93ia6c1OKXxOrUIgLm9N71Hp0tkflcwJDdRciq1lk7hyOp

-- Dumped from database version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: app_user; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.app_user (
    user_id integer NOT NULL,
    given_name character varying(60) NOT NULL,
    surname character varying(60) NOT NULL,
    email character varying(120) NOT NULL,
    affiliation character varying(150),
    country character varying(60),
    phone_number character varying(25)
);


--
-- Name: conference; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.conference (
    conference_id integer NOT NULL,
    name character varying(150) NOT NULL,
    acronym character varying(20) NOT NULL,
    description text,
    city character varying(80) NOT NULL,
    country character varying(60) NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    submission_deadline date NOT NULL,
    review_deadline date NOT NULL,
    CONSTRAINT conference_check CHECK ((end_date >= start_date))
);


--
-- Name: conference_session; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.conference_session (
    session_id integer NOT NULL,
    conference_id integer NOT NULL,
    title character varying(150) NOT NULL,
    session_date date NOT NULL,
    start_time time without time zone NOT NULL,
    end_time time without time zone NOT NULL,
    room_label character varying(40) NOT NULL,
    chair_id integer NOT NULL,
    CONSTRAINT conference_session_check CHECK ((end_time > start_time))
);


--
-- Name: paper; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.paper (
    paper_id integer NOT NULL,
    track_id integer NOT NULL,
    title character varying(250) NOT NULL,
    abstract text NOT NULL,
    submission_date date NOT NULL,
    status character varying(20) DEFAULT 'submitted'::character varying NOT NULL,
    session_id integer,
    CONSTRAINT paper_status_check CHECK (((status)::text = ANY ((ARRAY['submitted'::character varying, 'under review'::character varying, 'accepted'::character varying, 'rejected'::character varying, 'withdrawn'::character varying])::text[])))
);


--
-- Name: paper_author; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.paper_author (
    paper_id integer NOT NULL,
    author_id integer NOT NULL,
    author_position integer NOT NULL,
    is_corresponding boolean DEFAULT false NOT NULL,
    CONSTRAINT paper_author_author_position_check CHECK ((author_position > 0))
);


--
-- Name: track; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.track (
    track_id integer NOT NULL,
    conference_id integer NOT NULL,
    name character varying(120) NOT NULL,
    description text,
    research_area character varying(80),
    coordinator_id integer NOT NULL
);


--
-- Name: accepted_paper_schedule; Type: VIEW; Schema: public; Owner: -
--

CREATE VIEW public.accepted_paper_schedule AS
 SELECT p.paper_id,
    p.title AS paper_title,
    c.conference_id,
    c.acronym,
    t.name AS track_name,
    s.session_id,
    s.title AS session_title,
    s.session_date,
    s.start_time,
    s.end_time,
    s.room_label,
    (((cu.given_name)::text || ' '::text) || (cu.surname)::text) AS chair_name,
    (((au.given_name)::text || ' '::text) || (au.surname)::text) AS corresponding_author_name,
    au.email AS corresponding_author_email
   FROM ((((((public.paper p
     JOIN public.conference_session s ON ((s.session_id = p.session_id)))
     JOIN public.conference c ON ((c.conference_id = s.conference_id)))
     JOIN public.track t ON ((t.track_id = p.track_id)))
     JOIN public.app_user cu ON ((cu.user_id = s.chair_id)))
     JOIN public.paper_author pa ON (((pa.paper_id = p.paper_id) AND pa.is_corresponding)))
     JOIN public.app_user au ON ((au.user_id = pa.author_id)));


--
-- Name: app_user_user_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.app_user_user_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: app_user_user_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.app_user_user_id_seq OWNED BY public.app_user.user_id;


--
-- Name: author; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.author (
    author_id integer NOT NULL,
    orcid character varying(19)
);


--
-- Name: author_research_area; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.author_research_area (
    author_id integer NOT NULL,
    area_label character varying(80) NOT NULL
);


--
-- Name: conference_conference_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.conference_conference_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: conference_conference_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.conference_conference_id_seq OWNED BY public.conference.conference_id;


--
-- Name: conference_host; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.conference_host (
    conference_id integer NOT NULL,
    host_name character varying(150) NOT NULL
);


--
-- Name: conference_reviewer; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.conference_reviewer (
    conference_id integer NOT NULL,
    reviewer_id integer NOT NULL
);


--
-- Name: conference_session_session_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.conference_session_session_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: conference_session_session_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.conference_session_session_id_seq OWNED BY public.conference_session.session_id;


--
-- Name: paper_keyword; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.paper_keyword (
    paper_id integer NOT NULL,
    keyword character varying(80) NOT NULL
);


--
-- Name: paper_paper_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.paper_paper_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: paper_paper_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.paper_paper_id_seq OWNED BY public.paper.paper_id;


--
-- Name: paper_version; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.paper_version (
    paper_id integer NOT NULL,
    version_no integer NOT NULL,
    file_location character varying(300) NOT NULL,
    uploaded_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    change_note text,
    CONSTRAINT paper_version_version_no_check CHECK ((version_no > 0))
);


--
-- Name: review; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.review (
    review_id integer NOT NULL,
    paper_id integer NOT NULL,
    reviewer_id integer NOT NULL,
    overall_score integer NOT NULL,
    recommendation character varying(10) NOT NULL,
    comments_for_authors text NOT NULL,
    confidential_comments text,
    review_submission_date date NOT NULL,
    CONSTRAINT review_overall_score_check CHECK (((overall_score >= 1) AND (overall_score <= 5))),
    CONSTRAINT review_recommendation_check CHECK (((recommendation)::text = ANY ((ARRAY['accept'::character varying, 'reject'::character varying])::text[])))
);


--
-- Name: review_review_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.review_review_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: review_review_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.review_review_id_seq OWNED BY public.review.review_id;


--
-- Name: reviewer; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.reviewer (
    reviewer_id integer NOT NULL,
    years_experience integer NOT NULL,
    CONSTRAINT reviewer_years_experience_check CHECK ((years_experience >= 0))
);


--
-- Name: reviewer_expertise; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.reviewer_expertise (
    reviewer_id integer NOT NULL,
    area_label character varying(80) NOT NULL
);


--
-- Name: track_track_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.track_track_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: track_track_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.track_track_id_seq OWNED BY public.track.track_id;


--
-- Name: app_user user_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_user ALTER COLUMN user_id SET DEFAULT nextval('public.app_user_user_id_seq'::regclass);


--
-- Name: conference conference_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conference ALTER COLUMN conference_id SET DEFAULT nextval('public.conference_conference_id_seq'::regclass);


--
-- Name: conference_session session_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conference_session ALTER COLUMN session_id SET DEFAULT nextval('public.conference_session_session_id_seq'::regclass);


--
-- Name: paper paper_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paper ALTER COLUMN paper_id SET DEFAULT nextval('public.paper_paper_id_seq'::regclass);


--
-- Name: review review_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.review ALTER COLUMN review_id SET DEFAULT nextval('public.review_review_id_seq'::regclass);


--
-- Name: track track_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.track ALTER COLUMN track_id SET DEFAULT nextval('public.track_track_id_seq'::regclass);


--
-- Data for Name: app_user; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.app_user (user_id, given_name, surname, email, affiliation, country, phone_number) FROM stdin;
1	Arman	Armanov	arman.armanov@example.com	Nazarbayev University	Kazakhstan	+77001112233
2	Amina	Aminova	amina.aminova@example.com	KBTU	Kazakhstan	+77002223344
3	Bekzat	Nurlan	bekzat.nurlan@example.com	Astana IT University	Kazakhstan	+77003334455
4	Dana	Sarsen	dana.sarsen@example.com	Nazarbayev University	Kazakhstan	\N
5	Elena	Petrova	elena.petrova@example.com	TU Munich	Germany	+4915100000001
6	Farid	Karimov	farid.karimov@example.com	ADA University	Azerbaijan	\N
7	Gulnar	Omarova	gulnar.omarova@example.com	KIMEP University	Kazakhstan	+77004445566
8	Hiro	Tanaka	hiro.tanaka@example.com	University of Tokyo	Japan	+819000000008
9	Ivan	Novak	ivan.novak@example.com	Charles University	Czechia	\N
10	Julia	Meyer	julia.meyer@example.com	TU Berlin	Germany	+4915100000010
11	Karim	Seitov	karim.seitov@example.com	SDU University	Kazakhstan	\N
12	Laura	Smith	laura.smith@example.com	University of Edinburgh	UK	+441310000012
\.


--
-- Data for Name: author; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.author (author_id, orcid) FROM stdin;
1	0000-0001-0000-0001
2	0000-0001-0000-0002
3	\N
4	0000-0001-0000-0004
8	0000-0001-0000-0008
10	\N
11	0000-0001-0000-0011
\.


--
-- Data for Name: author_research_area; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.author_research_area (author_id, area_label) FROM stdin;
1	Databases
1	Machine Learning
2	Databases
3	Query Processing
4	Data Mining
8	Machine Learning
10	NLP
11	Databases
\.


--
-- Data for Name: conference; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.conference (conference_id, name, acronym, description, city, country, start_date, end_date, submission_deadline, review_deadline) FROM stdin;
1	International Conference on Databases	ICDB-2026	Data management research	Astana	Kazakhstan	2026-12-10	2026-12-12	2026-09-01	2026-11-01
2	Applied AI and Machine Learning Conference	AIML-2027	Applied AI	Berlin	Germany	2027-03-15	2027-03-17	2026-12-01	2027-01-15
3	Software Engineering Forum	SEF-2027	Practices in software engineering	Almaty	Kazakhstan	2027-05-20	2027-05-21	2027-02-01	2027-03-15
\.


--
-- Data for Name: conference_host; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.conference_host (conference_id, host_name) FROM stdin;
1	Nazarbayev University
1	Astana IT University
2	TU Berlin
3	Almaty Tech Hub
\.


--
-- Data for Name: conference_reviewer; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.conference_reviewer (conference_id, reviewer_id) FROM stdin;
1	5
1	6
1	7
1	8
1	9
2	6
2	8
2	10
2	12
3	9
3	12
\.


--
-- Data for Name: conference_session; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.conference_session (session_id, conference_id, title, session_date, start_time, end_time, room_label, chair_id) FROM stdin;
1	1	Opening Data Session	2026-12-10	09:00:00	10:30:00	A101	5
2	1	Query Optimisation	2026-12-10	11:00:00	12:30:00	A102	6
3	1	Poster Session (empty)	2026-12-11	14:00:00	15:30:00	Hall	7
4	2	ML Foundations	2027-03-15	09:00:00	10:30:00	B1	8
5	2	Berlin Workshop (empty)	2027-03-16	13:00:00	14:30:00	B2	10
\.


--
-- Data for Name: paper; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.paper (paper_id, track_id, title, abstract, submission_date, status, session_id) FROM stdin;
1	1	Adaptive Indexing for Column Stores	We propose an adaptive index that reduces scan cost.	2026-08-10	accepted	1
2	1	Compression Schemes for Time Series	A study of lightweight compression for time series.	2026-08-12	accepted	\N
3	2	Learned Cardinality Estimation	We use Machine Learning to estimate join cardinalities.	2026-08-15	accepted	2
4	2	Cost Models for Distributed Joins	A cost model for distributed join execution.	2026-08-20	under review	\N
5	2	Heuristic Join Ordering Revisited	We revisit join ordering heuristics.	2026-08-22	rejected	\N
6	3	Federated Training at the Edge	Applying machine learning on edge devices with limited memory.	2026-11-20	accepted	4
7	3	Active Learning Benchmarks	Benchmarks for active learning.	2026-11-25	submitted	\N
8	3	Neural Rankers Do Not Always Help	An empirical negative result.	2026-11-26	rejected	\N
9	4	Low-Resource Translation	Techniques for low-resource MACHINE LEARNING based translation.	2026-11-27	under review	\N
10	4	Sentiment Lexicons Revisited	Lexicon-based sentiment analysis.	2026-11-28	withdrawn	\N
11	1	Graph Storage Layouts	Layouts for graph data in relational stores.	2026-08-18	withdrawn	\N
12	2	Approximate Query Answering	Sampling for approximate answers.	2026-08-19	withdrawn	\N
\.


--
-- Data for Name: paper_author; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.paper_author (paper_id, author_id, author_position, is_corresponding) FROM stdin;
1	3	1	t
1	4	2	f
2	3	1	t
2	11	2	f
3	4	1	t
3	1	2	f
4	11	1	t
5	1	1	t
5	10	2	f
6	10	1	t
6	8	2	f
7	11	1	t
8	4	1	t
9	10	1	t
10	3	1	t
11	2	1	t
11	3	2	f
12	2	1	t
\.


--
-- Data for Name: paper_keyword; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.paper_keyword (paper_id, keyword) FROM stdin;
1	indexing
1	column store
2	compression
3	cardinality
3	learning
4	joins
5	join ordering
6	federated learning
7	active learning
8	ranking
9	translation
10	sentiment
11	graphs
11	storage
12	sampling
\.


--
-- Data for Name: paper_version; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.paper_version (paper_id, version_no, file_location, uploaded_at, change_note) FROM stdin;
1	1	/papers/1/v1.pdf	2026-08-10 10:00:00	\N
1	2	/papers/1/v2.pdf	2026-08-25 11:30:00	Added experiments
1	4	/papers/1/v4.pdf	2026-09-05 09:15:00	Camera-ready (v3 discarded)
2	1	/papers/2/v1.pdf	2026-08-12 14:00:00	\N
3	1	/papers/3/v1.pdf	2026-08-15 16:20:00	\N
3	2	/papers/3/v2.pdf	2026-09-01 12:00:00	Revised model
4	1	/papers/4/v1.pdf	2026-08-20 08:45:00	\N
5	1	/papers/5/v1.pdf	2026-08-22 18:10:00	\N
6	1	/papers/6/v1.pdf	2026-11-20 10:10:00	\N
6	3	/papers/6/v3.pdf	2026-11-22 13:00:00	Final
7	1	/papers/7/v1.pdf	2026-11-25 09:00:00	\N
8	1	/papers/8/v1.pdf	2026-11-26 09:30:00	\N
9	1	/papers/9/v1.pdf	2026-11-27 17:00:00	\N
10	1	/papers/10/v1.pdf	2026-11-28 10:00:00	\N
11	1	/papers/11/v1.pdf	2026-08-18 12:00:00	\N
12	1	/papers/12/v1.pdf	2026-08-19 12:00:00	\N
\.


--
-- Data for Name: review; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.review (review_id, paper_id, reviewer_id, overall_score, recommendation, comments_for_authors, confidential_comments, review_submission_date) FROM stdin;
1	1	5	4	accept	Solid work.	\N	2026-09-10
2	1	6	5	accept	Excellent.	Strong accept	2026-09-11
3	1	7	3	accept	Needs more baselines.	\N	2026-09-12
4	2	5	4	accept	Good evaluation.	\N	2026-09-12
5	3	6	5	accept	Novel idea.	\N	2026-09-13
6	3	8	4	accept	Well written.	\N	2026-09-14
7	5	5	2	reject	Weak novelty.	\N	2026-09-15
8	5	7	1	reject	Flawed analysis.	Possible errors	2026-09-16
9	4	6	3	accept	Promising.	\N	2026-09-17
10	6	12	5	accept	Great paper.	\N	2026-12-05
11	6	6	4	accept	Good.	\N	2026-12-06
12	8	12	2	reject	Not convincing.	\N	2026-12-07
13	8	8	2	reject	Limited scope.	\N	2026-12-08
14	9	6	3	reject	Insufficient data.	\N	2026-12-09
15	11	5	3	reject	Unclear contribution.	\N	2026-09-18
\.


--
-- Data for Name: reviewer; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.reviewer (reviewer_id, years_experience) FROM stdin;
5	6
6	5
7	2
8	4
9	10
10	1
12	8
\.


--
-- Data for Name: reviewer_expertise; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.reviewer_expertise (reviewer_id, area_label) FROM stdin;
5	Databases
5	Data Mining
6	Databases
6	Query Processing
7	Databases
8	Databases
8	Machine Learning
9	Software Engineering
10	Machine Learning
10	NLP
12	Machine Learning
12	Software Engineering
\.


--
-- Data for Name: track; Type: TABLE DATA; Schema: public; Owner: -
--

COPY public.track (track_id, conference_id, name, description, research_area, coordinator_id) FROM stdin;
1	1	Data Management	Storage and indexing	Databases	5
2	1	Query Processing	Optimisation and execution	Databases	6
3	2	Machine Learning	ML applications	Machine Learning	8
4	2	NLP	Language technologies	NLP	10
5	1	Data Privacy	Privacy-preserving data (no papers yet)	Databases	5
6	3	Agile Practices	Agile and DevOps (no papers yet)	Software Engineering	12
\.


--
-- Name: app_user_user_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.app_user_user_id_seq', 12, true);


--
-- Name: conference_conference_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.conference_conference_id_seq', 3, true);


--
-- Name: conference_session_session_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.conference_session_session_id_seq', 5, true);


--
-- Name: paper_paper_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.paper_paper_id_seq', 12, true);


--
-- Name: review_review_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.review_review_id_seq', 15, true);


--
-- Name: track_track_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('public.track_track_id_seq', 6, true);


--
-- Name: app_user app_user_email_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_user
    ADD CONSTRAINT app_user_email_key UNIQUE (email);


--
-- Name: app_user app_user_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.app_user
    ADD CONSTRAINT app_user_pkey PRIMARY KEY (user_id);


--
-- Name: author author_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.author
    ADD CONSTRAINT author_pkey PRIMARY KEY (author_id);


--
-- Name: author_research_area author_research_area_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.author_research_area
    ADD CONSTRAINT author_research_area_pkey PRIMARY KEY (author_id, area_label);


--
-- Name: conference conference_acronym_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conference
    ADD CONSTRAINT conference_acronym_key UNIQUE (acronym);


--
-- Name: conference_host conference_host_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conference_host
    ADD CONSTRAINT conference_host_pkey PRIMARY KEY (conference_id, host_name);


--
-- Name: conference conference_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conference
    ADD CONSTRAINT conference_pkey PRIMARY KEY (conference_id);


--
-- Name: conference_reviewer conference_reviewer_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conference_reviewer
    ADD CONSTRAINT conference_reviewer_pkey PRIMARY KEY (conference_id, reviewer_id);


--
-- Name: conference_session conference_session_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conference_session
    ADD CONSTRAINT conference_session_pkey PRIMARY KEY (session_id);


--
-- Name: paper_author paper_author_paper_id_author_position_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paper_author
    ADD CONSTRAINT paper_author_paper_id_author_position_key UNIQUE (paper_id, author_position);


--
-- Name: paper_author paper_author_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paper_author
    ADD CONSTRAINT paper_author_pkey PRIMARY KEY (paper_id, author_id);


--
-- Name: paper_keyword paper_keyword_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paper_keyword
    ADD CONSTRAINT paper_keyword_pkey PRIMARY KEY (paper_id, keyword);


--
-- Name: paper paper_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paper
    ADD CONSTRAINT paper_pkey PRIMARY KEY (paper_id);


--
-- Name: paper_version paper_version_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paper_version
    ADD CONSTRAINT paper_version_pkey PRIMARY KEY (paper_id, version_no);


--
-- Name: review review_paper_id_reviewer_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_paper_id_reviewer_id_key UNIQUE (paper_id, reviewer_id);


--
-- Name: review review_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_pkey PRIMARY KEY (review_id);


--
-- Name: reviewer_expertise reviewer_expertise_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reviewer_expertise
    ADD CONSTRAINT reviewer_expertise_pkey PRIMARY KEY (reviewer_id, area_label);


--
-- Name: reviewer reviewer_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reviewer
    ADD CONSTRAINT reviewer_pkey PRIMARY KEY (reviewer_id);


--
-- Name: track track_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.track
    ADD CONSTRAINT track_pkey PRIMARY KEY (track_id);


--
-- Name: one_corresponding_per_paper; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX one_corresponding_per_paper ON public.paper_author USING btree (paper_id) WHERE is_corresponding;


--
-- Name: author author_author_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.author
    ADD CONSTRAINT author_author_id_fkey FOREIGN KEY (author_id) REFERENCES public.app_user(user_id) ON DELETE CASCADE;


--
-- Name: author_research_area author_research_area_author_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.author_research_area
    ADD CONSTRAINT author_research_area_author_id_fkey FOREIGN KEY (author_id) REFERENCES public.author(author_id) ON DELETE CASCADE;


--
-- Name: conference_host conference_host_conference_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conference_host
    ADD CONSTRAINT conference_host_conference_id_fkey FOREIGN KEY (conference_id) REFERENCES public.conference(conference_id) ON DELETE CASCADE;


--
-- Name: conference_reviewer conference_reviewer_conference_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conference_reviewer
    ADD CONSTRAINT conference_reviewer_conference_id_fkey FOREIGN KEY (conference_id) REFERENCES public.conference(conference_id) ON DELETE CASCADE;


--
-- Name: conference_reviewer conference_reviewer_reviewer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conference_reviewer
    ADD CONSTRAINT conference_reviewer_reviewer_id_fkey FOREIGN KEY (reviewer_id) REFERENCES public.reviewer(reviewer_id) ON DELETE CASCADE;


--
-- Name: conference_session conference_session_chair_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conference_session
    ADD CONSTRAINT conference_session_chair_id_fkey FOREIGN KEY (chair_id) REFERENCES public.reviewer(reviewer_id) ON DELETE RESTRICT;


--
-- Name: conference_session conference_session_conference_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.conference_session
    ADD CONSTRAINT conference_session_conference_id_fkey FOREIGN KEY (conference_id) REFERENCES public.conference(conference_id) ON DELETE CASCADE;


--
-- Name: paper_author paper_author_author_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paper_author
    ADD CONSTRAINT paper_author_author_id_fkey FOREIGN KEY (author_id) REFERENCES public.author(author_id) ON DELETE RESTRICT;


--
-- Name: paper_author paper_author_paper_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paper_author
    ADD CONSTRAINT paper_author_paper_id_fkey FOREIGN KEY (paper_id) REFERENCES public.paper(paper_id) ON DELETE CASCADE;


--
-- Name: paper_keyword paper_keyword_paper_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paper_keyword
    ADD CONSTRAINT paper_keyword_paper_id_fkey FOREIGN KEY (paper_id) REFERENCES public.paper(paper_id) ON DELETE CASCADE;


--
-- Name: paper paper_session_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paper
    ADD CONSTRAINT paper_session_id_fkey FOREIGN KEY (session_id) REFERENCES public.conference_session(session_id) ON DELETE SET NULL;


--
-- Name: paper paper_track_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paper
    ADD CONSTRAINT paper_track_id_fkey FOREIGN KEY (track_id) REFERENCES public.track(track_id) ON DELETE RESTRICT;


--
-- Name: paper_version paper_version_paper_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.paper_version
    ADD CONSTRAINT paper_version_paper_id_fkey FOREIGN KEY (paper_id) REFERENCES public.paper(paper_id) ON DELETE CASCADE;


--
-- Name: review review_paper_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_paper_id_fkey FOREIGN KEY (paper_id) REFERENCES public.paper(paper_id) ON DELETE CASCADE;


--
-- Name: review review_reviewer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_reviewer_id_fkey FOREIGN KEY (reviewer_id) REFERENCES public.reviewer(reviewer_id) ON DELETE RESTRICT;


--
-- Name: reviewer_expertise reviewer_expertise_reviewer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reviewer_expertise
    ADD CONSTRAINT reviewer_expertise_reviewer_id_fkey FOREIGN KEY (reviewer_id) REFERENCES public.reviewer(reviewer_id) ON DELETE CASCADE;


--
-- Name: reviewer reviewer_reviewer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.reviewer
    ADD CONSTRAINT reviewer_reviewer_id_fkey FOREIGN KEY (reviewer_id) REFERENCES public.app_user(user_id) ON DELETE CASCADE;


--
-- Name: track track_conference_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.track
    ADD CONSTRAINT track_conference_id_fkey FOREIGN KEY (conference_id) REFERENCES public.conference(conference_id) ON DELETE CASCADE;


--
-- Name: track track_coordinator_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.track
    ADD CONSTRAINT track_coordinator_id_fkey FOREIGN KEY (coordinator_id) REFERENCES public.reviewer(reviewer_id) ON DELETE RESTRICT;


--
-- PostgreSQL database dump complete
--

\unrestrict cjaLOt7jeFQPcOY4H93ia6c1OKXxOrUIgLm9N71Hp0tkflcwJDdRciq1lk7hyOp

