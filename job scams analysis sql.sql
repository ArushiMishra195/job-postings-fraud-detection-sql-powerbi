/********************************************************************
PROJECT: JOB POSTINGS - FAKE VS REAL ANALYSIS
AUTHOR: ARUSHI MISHRA
DESCRIPTION:
   This SQL Script performs:
   #Database Creation
   #Table Creation
   #Data Cleaning
   #Feature engineering(derived columns)
   #Exploratory data analysis
   #Summary views for Power BI dashboards
   #Master cleaned dataset for export
   
This file is meant for an end-to-end SQL +Power BI analytics project.

************************************************************************/

##STEP 1: CREATE DATABASE AND TABLES
CREATE DATABASE job_posting_db;
USE job_posting_db;

CREATE TABLE job_postings (
    job_id INT PRIMARY KEY,
    title TEXT,
    location TEXT,
    department TEXT,
    salary_range VARCHAR(100),
    telecommuting TINYINT,
    has_company_logo TINYINT,
    has_questions TINYINT,
    employment_type VARCHAR(50),
    required_experience VARCHAR(50),
    required_education VARCHAR(50),
    industry VARCHAR(100),
    `function` VARCHAR(100),
    fraudulent TINYINT
);

SET GLOBAL local_infile = 1;

SET SQL_SAFE_UPDATES = 0;
SET SQL_SAFE_UPDATES = 1;

##STEP:2 DATA CLEANING
-- Replace NULL or Blank values with standardized text
UPDATE job_postings
SET
   salary_range = COALESCE(NULLIF(salary_range,  ''), 'Not Provided'),
   department = COALESCE(NULLIF(department,  ''), 'Unknown'),
   industry = COALESCE(NULLIF(industry,  ''), 'Unknown'),
   required_education = COALESCE(NULLIF(required_education,  ''), 'Not Specified'),
   required_experience = COALESCE(NULLIF(required_experience,  ''), 'Not Specified'),
   title = COALESCE(NULLIF(title,  ''), 'Not Specified'),
   employment_type = COALESCE(NULLIF(employment_type,  ''), 'Unknown');
   
##STEP 3: FEATURE ENGINEERING
-- Add Salary Flag(Has Salary vs No Salary)
ALTER TABLE job_postings
ADD COLUMN salary_flag VARCHAR(20);

UPDATE job_postings
SET salary_flag = CASE
                     WHEN salary_range = 'Not Provided' THEN 'No Salary'
                     ELSE 'Has Salary'
				  END;
                  
-- Add Remote vs Onsite Flag
ALTER TABLE job_postings
ADD COLUMN remote_flag VARCHAR(10);

UPDATE job_postings
SET remote_flag = CASE
                    WHEN telecommuting = 1 THEN 'Remote'
                    ELSE 'Onsite'
				  END;

-- Add Logo vs No Logo Flag
ALTER TABLE job_postings
ADD COLUMN logo_flag VARCHAR(10);

UPDATE job_postings
SET logo_flag = CASE
                  WHEN has_company_logo = 1 THEN 'Logo'
                  ELSE 'No Logo'
				END;
                
##STEP 4: RAW EXPLORATORY ANALYSIS
-- Total number of job postings
SELECT COUNT(*) FROM job_postings;
-- Sample preview
SELECT * 
FROM job_postings 
LIMIT 5;

-- This query counts how many job postings are real and how many are fake
SELECT fraudulent, COUNT(*) AS total_jobs           -- 0 = real, 1 = fake
FROM job_postings									-- total number of jobs in each category
GROUP BY fraudulent;

-- This finds most common job titles in fake postings
SELECT title, COUNT(*) AS fake_count      -- how many times each fake title appears
FROM job_postings
WHERE fraudulent = 1                      -- only fake job listings
GROUP BY title
ORDER BY fake_count DESC;                 -- show most frequent titles first

-- This shows which industries have the most fake job postings
SELECT industry, COUNT(*) AS fake_jobs
FROM job_postings
WHERE fraudulent = 1
GROUP BY industry
ORDER BY fake_jobs DESC;

-- This shows what percentage of jobs are fake for each education level
SELECT required_education,
    COUNT(*) AS total_jobs,                                -- total jobs for that education level
    SUM(fraudulent) AS fake_jobs,                          -- how many of those were fake
    ROUND(SUM(fraudulent)/COUNT(*) * 100, 2) AS fake_percentage  -- % of fake jobs
FROM job_postings
GROUP BY required_education
ORDER BY fake_percentage DESC;

-- This shows which employment types (Full-time, Part-time, etc.) are targeted most
SELECT employment_type,
       COUNT(*) AS total_jobs,
       SUM(fraudulent) AS fake_jobs,
       ROUND(SUM(fraudulent)/COUNT(*) * 100, 2) AS fake_percentage
FROM job_postings
GROUP BY employment_type
ORDER BY fake_percentage DESC;

-- this shows whether fake job postings have salaries listed or not
SELECT fraudulent,
       COUNT(salary_range) AS jobs_with_salary,
	    COUNT(*) AS total_jobs,
       ROUND(COUNT(salary_range)/COUNT(*) * 100, 2) AS percent_with_salary
FROM job_postings
GROUP BY fraudulent;

-- this shows top departments in fake jobs
SELECT department,
      COUNT(*) AS fake_jobs
FROM job_postings
WHERE fraudulent = 1
GROUP BY department
ORDER BY fake_jobs DESC;

#STEP 5: ADVANCED FRAUD-PATTERN QUERIES
-- Logo vs Flag jobs
SELECT logo_flag,
      COUNT(*) AS total_jobs,
      SUM(fraudulent) AS fake_jobs,
      ROUND(SUM(fraudulent)/COUNT(*) * 100, 2) AS fake_percentage
FROM job_postings
GROUP BY logo_flag
ORDER BY fake_percentage DESC;

-- Remote vs Onsite fraud comparison
SELECT remote_flag,
	   COUNT(*) AS total_jobs,
       SUM(fraudulent) AS fake_jobs,
       ROUND(SUM(fraudulent)/COUNT(*) * 100, 2) AS fake_percentage
FROM job_postings
GROUP BY remote_flag
ORDER BY fake_percentage DESC;

-- Does asking questions reduce fraud?
SELECT has_questions,
      COUNT(*) AS total_jobs,
      SUM(fraudulent) AS fake_jobs,
      ROUND(SUM(fraudulent)/COUNT(*) * 100, 2) AS fake_percentage
FROM job_postings
GROUP BY has_questions
ORDER BY fake_percentage DESC;

-- Education + 	Employment Type Risk Matrix
SELECT required_education,
       employment_type,
       COUNT(*) AS total,
       SUM(fraudulent) AS fake_jobs,
       ROUND(SUM(fraudulent)/COUNT(*) * 100, 2) AS fake_percentage
FROM job_postings
GROUP BY required_education, employment_type
ORDER BY fake_percentage DESC;

-- Industry + Remote Job Risk
SELECT industry,
       remote_flag,
       COUNT(*) AS total,
       SUM(fraudulent) AS fake_jobs,
       ROUND(SUM(fraudulent)/COUNT(*) * 100, 2) AS fake_percentage
FROM job_postings
GROUP BY industry, remote_flag
ORDER BY fake_percentage DESC;

-- Salary Flag + Department Risk
SELECT department,
       salary_flag,
       COUNT(*) AS total,
       SUM(fraudulent) AS fake_jobs,
       ROUND(SUM(fraudulent)/COUNT(*) * 100, 2) AS fake_percentage
FROM job_postings
GROUP BY department, salary_flag
ORDER BY fake_percentage DESC;

-- Top 10 industries targeted by scammers
SELECT industry, SUM(fraudulent) AS fake_jobs
FROM job_postings
GROUP BY industry
ORDER BY fake_jobs DESC
LIMIT 10;

-- Top 10 real job titles
SELECT title, COUNT(*) AS real_count
FROM job_postings
WHERE fraudulent = 0
GROUP BY title
ORDER BY real_count DESC
LIMIT 10;

-- Top 10 fake job titles
SELECT title, COUNT(*) AS fake_count
FROM job_postings
WHERE fraudulent = 1
GROUP BY title
ORDER BY fake_count DESC
LIMIT 10;

-- Fraud probability matrix (multiple factors)
SELECT 
    employment_type,
    salary_flag,
    remote_flag,
    logo_flag,
    COUNT(*) AS total_jobs,
    SUM(fraudulent) AS fake_jobs,
    ROUND(SUM(fraudulent)/COUNT(*) * 100, 2) AS fraud_probability
FROM job_postings
GROUP BY employment_type, salary_flag, remote_flag, logo_flag
ORDER BY fraud_probability DESC;

##STEP 6: SUMMARY VIEWS FOR POWER BI

CREATE OR REPLACE VIEW vw_fake_real_summary AS
SELECT fraudulent, COUNT(*) AS total_jobs
FROM job_postings
GROUP BY fraudulent;

CREATE OR REPLACE VIEW vw_fake_by_education AS
SELECT required_education,
       COUNT(*) AS total_jobs,
       SUM(fraudulent) AS fake_jobs,
       ROUND(SUM(fraudulent)/COUNT(*) * 100, 2) AS fake_percentage
FROM job_postings
GROUP BY required_education;

CREATE OR REPLACE VIEW vw_fake_by_industry AS
SELECT industry, COUNT(*) AS fake_jobs
FROM job_postings
WHERE fraudulent = 1
GROUP BY industry;

CREATE OR REPLACE VIEW vw_fake_by_employment_type AS
SELECT employment_type,
       COUNT(*) AS total_jobs,
       SUM(fraudulent) AS fake_jobs,
       ROUND(SUM(fraudulent)/COUNT(*) * 100, 2) AS fake_percentage
FROM job_postings
GROUP BY employment_type;

#MASTER CLEANED DATASET

CREATE OR REPLACE VIEW vw_job_postings_cleaned AS
SELECT 
    job_id,
    title,
    location,
    department,
    industry,
    employment_type,
    required_experience,
    required_education,
    salary_range,
    salary_flag,
    remote_flag,
    logo_flag,
    has_questions,
    telecommuting,
    fraudulent
FROM job_postings;

#Export Clean Data for Power BI 
SELECT *
FROM vw_job_postings_cleaned;








