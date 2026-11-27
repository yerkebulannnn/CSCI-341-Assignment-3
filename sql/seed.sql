-- CSCI 341 Assignment 3 : seed data (fictional). Run after schema.sql.
INSERT INTO app_user(user_id,given_name,surname,email,affiliation,country,phone_number) VALUES
 (1,'Arman','Armanov','arman.armanov@example.com','Nazarbayev University','Kazakhstan','+77001112233'),
 (2,'Amina','Aminova','amina.aminova@example.com','KBTU','Kazakhstan','+77002223344'),
 (3,'Bekzat','Nurlan','bekzat.nurlan@example.com','Astana IT University','Kazakhstan','+77003334455'),
 (4,'Dana','Sarsen','dana.sarsen@example.com','Nazarbayev University','Kazakhstan',NULL),
 (5,'Elena','Petrova','elena.petrova@example.com','TU Munich','Germany','+4915100000001'),
 (6,'Farid','Karimov','farid.karimov@example.com','ADA University','Azerbaijan',NULL),
 (7,'Gulnar','Omarova','gulnar.omarova@example.com','KIMEP University','Kazakhstan','+77004445566'),
 (8,'Hiro','Tanaka','hiro.tanaka@example.com','University of Tokyo','Japan','+819000000008'),
 (9,'Ivan','Novak','ivan.novak@example.com','Charles University','Czechia',NULL),
 (10,'Julia','Meyer','julia.meyer@example.com','TU Berlin','Germany','+4915100000010'),
 (11,'Karim','Seitov','karim.seitov@example.com','SDU University','Kazakhstan',NULL),
 (12,'Laura','Smith','laura.smith@example.com','University of Edinburgh','UK','+441310000012');
INSERT INTO author(author_id,orcid) VALUES
 (1,'0000-0001-0000-0001'),(2,'0000-0001-0000-0002'),(3,NULL),(4,'0000-0001-0000-0004'),
 (8,'0000-0001-0000-0008'),(10,NULL),(11,'0000-0001-0000-0011');
INSERT INTO author_research_area VALUES
 (1,'Databases'),(1,'Machine Learning'),(2,'Databases'),(3,'Query Processing'),(4,'Data Mining'),
 (8,'Machine Learning'),(10,'NLP'),(11,'Databases');
INSERT INTO reviewer(reviewer_id,years_experience) VALUES
 (5,6),(6,5),(7,2),(8,4),(9,10),(10,1),(12,8);
INSERT INTO reviewer_expertise VALUES
 (5,'Databases'),(5,'Data Mining'),(6,'Databases'),(6,'Query Processing'),(7,'Databases'),
 (8,'Databases'),(8,'Machine Learning'),(9,'Software Engineering'),(10,'Machine Learning'),
 (10,'NLP'),(12,'Machine Learning'),(12,'Software Engineering');

INSERT INTO conference(conference_id,name,acronym,description,city,country,start_date,end_date,submission_deadline,review_deadline) VALUES
 (1,'International Conference on Databases','ICDB-2026','Data management research','Astana','Kazakhstan','2026-12-10','2026-12-12','2026-09-01','2026-11-01'),
 (2,'Applied AI and Machine Learning Conference','AIML-2027','Applied AI','Berlin','Germany','2027-03-15','2027-03-17','2026-12-01','2027-01-15'),
 (3,'Software Engineering Forum','SEF-2027','Practices in software engineering','Almaty','Kazakhstan','2027-05-20','2027-05-21','2027-02-01','2027-03-15');
INSERT INTO conference_host VALUES
 (1,'Nazarbayev University'),(1,'Astana IT University'),(2,'TU Berlin'),(3,'Almaty Tech Hub');
INSERT INTO conference_reviewer VALUES
 (1,5),(1,6),(1,7),(1,8),(1,9),
 (2,6),(2,8),(2,10),(2,12),
 (3,9),(3,12);
INSERT INTO track(track_id,conference_id,name,description,research_area,coordinator_id) VALUES
 (1,1,'Data Management','Storage and indexing','Databases',5),
 (2,1,'Query Processing','Optimisation and execution','Databases',6),
 (3,2,'Machine Learning','ML applications','Machine Learning',8),
 (4,2,'NLP','Language technologies','NLP',10),
 (5,1,'Data Privacy','Privacy-preserving data (no papers yet)','Databases',5),
 (6,3,'Agile Practices','Agile and DevOps (no papers yet)','Software Engineering',12);
INSERT INTO conference_session(session_id,conference_id,title,session_date,start_time,end_time,room_label,chair_id) VALUES
 (1,1,'Opening Data Session','2026-12-10','09:00','10:30','A101',5),
 (2,1,'Query Optimisation','2026-12-10','11:00','12:30','A102',6),
 (3,1,'Poster Session (empty)','2026-12-11','14:00','15:30','Hall',7),
 (4,2,'ML Foundations','2027-03-15','09:00','10:30','B1',8),
 (5,2,'Berlin Workshop (empty)','2027-03-16','13:00','14:30','B2',10);

INSERT INTO paper(paper_id,track_id,title,abstract,submission_date,status,session_id) VALUES
 (1,1,'Adaptive Indexing for Column Stores','We propose an adaptive index that reduces scan cost.','2026-08-10','accepted',1),
 (2,1,'Compression Schemes for Time Series','A study of lightweight compression for time series.','2026-08-12','accepted',NULL),
 (3,2,'Learned Cardinality Estimation','We use Machine Learning to estimate join cardinalities.','2026-08-15','accepted',2),
 (4,2,'Cost Models for Distributed Joins','A cost model for distributed join execution.','2026-08-20','under review',NULL),
 (5,2,'Heuristic Join Ordering Revisited','We revisit join ordering heuristics.','2026-08-22','rejected',NULL),
 (6,3,'Federated Training at the Edge','Applying machine learning on edge devices with limited memory.','2026-11-20','accepted',4),
 (7,3,'Active Learning Benchmarks','Benchmarks for active learning.','2026-11-25','submitted',NULL),
 (8,3,'Neural Rankers Do Not Always Help','An empirical negative result.','2026-11-26','rejected',NULL),
 (9,4,'Low-Resource Translation','Techniques for low-resource MACHINE LEARNING based translation.','2026-11-27','under review',NULL),
 (10,4,'Sentiment Lexicons Revisited','Lexicon-based sentiment analysis.','2026-11-28','withdrawn',NULL),
 (11,1,'Graph Storage Layouts','Layouts for graph data in relational stores.','2026-08-18','withdrawn',NULL),
 (12,2,'Approximate Query Answering','Sampling for approximate answers.','2026-08-19','withdrawn',NULL);
INSERT INTO paper_keyword VALUES
 (1,'indexing'),(1,'column store'),(2,'compression'),(3,'cardinality'),(3,'learning'),(4,'joins'),
 (5,'join ordering'),(6,'federated learning'),(7,'active learning'),(8,'ranking'),(9,'translation'),
 (10,'sentiment'),(11,'graphs'),(11,'storage'),(12,'sampling');
INSERT INTO paper_author(paper_id,author_id,author_position,is_corresponding) VALUES
 (1,3,1,TRUE),(1,4,2,FALSE),(2,3,1,TRUE),(2,11,2,FALSE),(3,4,1,TRUE),(3,1,2,FALSE),
 (4,11,1,TRUE),(5,1,1,TRUE),(5,10,2,FALSE),(6,10,1,TRUE),(6,8,2,FALSE),(7,11,1,TRUE),
 (8,4,1,TRUE),(9,10,1,TRUE),(10,3,1,TRUE),(11,2,1,TRUE),(11,3,2,FALSE),(12,2,1,TRUE);
INSERT INTO paper_version(paper_id,version_no,file_location,uploaded_at,change_note) VALUES
 (1,1,'/papers/1/v1.pdf','2026-08-10 10:00',NULL),
 (1,2,'/papers/1/v2.pdf','2026-08-25 11:30','Added experiments'),
 (1,4,'/papers/1/v4.pdf','2026-09-05 09:15','Camera-ready (v3 discarded)'),
 (2,1,'/papers/2/v1.pdf','2026-08-12 14:00',NULL),
 (3,1,'/papers/3/v1.pdf','2026-08-15 16:20',NULL),
 (3,2,'/papers/3/v2.pdf','2026-09-01 12:00','Revised model'),
 (4,1,'/papers/4/v1.pdf','2026-08-20 08:45',NULL),
 (5,1,'/papers/5/v1.pdf','2026-08-22 18:10',NULL),
 (6,1,'/papers/6/v1.pdf','2026-11-20 10:10',NULL),
 (6,3,'/papers/6/v3.pdf','2026-11-22 13:00','Final'),
 (7,1,'/papers/7/v1.pdf','2026-11-25 09:00',NULL),
 (8,1,'/papers/8/v1.pdf','2026-11-26 09:30',NULL),
 (9,1,'/papers/9/v1.pdf','2026-11-27 17:00',NULL),
 (10,1,'/papers/10/v1.pdf','2026-11-28 10:00',NULL),
 (11,1,'/papers/11/v1.pdf','2026-08-18 12:00',NULL),
 (12,1,'/papers/12/v1.pdf','2026-08-19 12:00',NULL);
INSERT INTO review(review_id,paper_id,reviewer_id,overall_score,recommendation,comments_for_authors,confidential_comments,review_submission_date) VALUES
 (1,1,5,4,'accept','Solid work.',NULL,'2026-09-10'),
 (2,1,6,5,'accept','Excellent.','Strong accept','2026-09-11'),
 (3,1,7,3,'accept','Needs more baselines.',NULL,'2026-09-12'),
 (4,2,5,4,'accept','Good evaluation.',NULL,'2026-09-12'),
 (5,3,6,5,'accept','Novel idea.',NULL,'2026-09-13'),
 (6,3,8,4,'accept','Well written.',NULL,'2026-09-14'),
 (7,5,5,2,'reject','Weak novelty.',NULL,'2026-09-15'),
 (8,5,7,1,'reject','Flawed analysis.','Possible errors','2026-09-16'),
 (9,4,6,3,'accept','Promising.',NULL,'2026-09-17'),
 (10,6,12,5,'accept','Great paper.',NULL,'2026-12-05'),
 (11,6,6,4,'accept','Good.',NULL,'2026-12-06'),
 (12,8,12,2,'reject','Not convincing.',NULL,'2026-12-07'),
 (13,8,8,2,'reject','Limited scope.',NULL,'2026-12-08'),
 (14,9,6,3,'reject','Insufficient data.',NULL,'2026-12-09'),
 (15,11,5,3,'reject','Unclear contribution.',NULL,'2026-09-18');

-- keep SERIAL sequences in step with the explicit ids above
SELECT setval(pg_get_serial_sequence('app_user','user_id'),(SELECT MAX(user_id) FROM app_user));
SELECT setval(pg_get_serial_sequence('conference','conference_id'),(SELECT MAX(conference_id) FROM conference));
SELECT setval(pg_get_serial_sequence('track','track_id'),(SELECT MAX(track_id) FROM track));
SELECT setval(pg_get_serial_sequence('conference_session','session_id'),(SELECT MAX(session_id) FROM conference_session));
SELECT setval(pg_get_serial_sequence('paper','paper_id'),(SELECT MAX(paper_id) FROM paper));
SELECT setval(pg_get_serial_sequence('review','review_id'),(SELECT MAX(review_id) FROM review));
