SELECT '2023-02-19'::DATE,
'123' :: INTEGER,
'TRUE'::BOOLEAN,
'3.14'::REAL;
SELECT
job_title_short AS title,
job_location AS location,
job_posted_date::DATE AS DATE
FROM job_postings_fact
--practice problem 1: find average salary--
SELECT * 
FROM job_postings_fact
SELECT 
job_schedule_type,
AVG(salary_year_avg) AS yearly_avg,
AVG(salary_hour_avg) AS hourly_avg
FROM job_postings_fact
WHERE job_posted_date::DATE > '2023-06-01'
GROUP BY job_schedule_type
ORDER BY job_schedule_type
--practice problem 2: count job postings each month--
SELECT
EXTRACT(month FROM job_posted_date AT TIME ZONE 'UTC' AT TIME ZONE 'America/New_York') AS month,
COUNT(job_id)
FROM job_postings_fact
GROUP BY MONTH
ORDER BY MONTH
--practice problem 3: join table, date extraction--
SELECT
company_dim.name AS company_name,
COUNT(job_postings_fact.job_id) AS count
FROM job_postings_fact INNER JOIN company_dim ON job_postings_fact.company_id = company_dim.company_id
WHERE job_postings_fact.job_health_insurance = 'TRUE'
AND EXTRACT(QUARTER FROM job_posted_date::DATE) = '2'
GROUP BY company_dim.name
HAVING COUNT(job_postings_fact.job_id) > 0
ORDER BY count DESC
--practice problem 1 CASE statement--
SELECT
job_id,
job_title,
job_title_short,
salary_year_avg,
CASE
WHEN salary_year_avg >= 100000 THEN 'high salary'
WHEN salary_year_avg >= 60000 THEN 'Standard salary'
ELSE 'Low salary'
END AS salary_category
FROM job_postings_fact
WHERE job_title_short = 'Data Analyst' and salary_year_avg IS NOT NULL
ORDER BY salary_year_avg DESC
--practice problem 2--
SELECT 
COUNT (DISTINCT company_id),
CASE 
WHEN job_work_from_home = 'TRUE' THEN 'WFH'
ELSE 'on-site'
END AS job_type
FROM job_postings_fact
GROUP BY job_type
--practice problem 3 --
SELECT job_id,
salary_year_avg,
CASE
WHEN job_title ILIKE '%Senior%' THEN 'Senior'
WHEN job_title ILIKE '%Manager%' or job_title ILIKE '%Lead%' THEN 'Lead/Manager'
WHEN job_title ILIKE '%Junior%'or job_title ILIKE '%Entry%' THEN 'Junior/Entry'
ELSE 'Not specified'
END AS experience_level,
CASE
WHEN job_work_from_home = 'TRUE' THEN 'YES'
ELSE 'NO'
END AS remote_option
FROM job_postings_fact
WHERE salary_year_avg IS NOT NULL
ORDER BY job_id
--Subquery pp1--
SELECT
skills_dim.skill_id,
skills_dim.skills AS top_skills_in_demand
FROM --subquery--
(SELECT
skill_id,
COUNT(job_id) AS skill_count
FROM skills_job_dim
GROUP BY skill_id
ORDER BY skill_count DESC
LIMIT 5) AS Frequency LEFT JOIN skills_dim
ON  Frequency.skill_id = skills_dim.skill_id
ORDER BY frequency.skill_count DESC
--pp2--
SELECT 
company_id AS company_id,
name AS company_name,
CASE
WHEN job_count <10 THEN 'Small'
WHEN job_count BETWEEN 10 AND 50 THEN 'MEDIUM'
ELSE 'LARGE'
END AS company_size
FROM 
(SELECT
company_dim.company_id,
company_dim.name,
COUNT(job_id) AS job_count
FROM company_dim INNER JOIN job_postings_fact
ON company_dim.company_id=job_postings_fact.company_id
GROUP BY company_dim.company_id, company_dim.name) AS jobs_count
--pp3--
--Trial 1, lengthy, confusing, unneccessary codes
SELECT company_dim.name
FROM company_dim INNER JOIN 
(SELECT
company_dim.company_id,
company_dim.name,
AVG(job_postings_fact.salary_year_avg) AS company_avg_salary
FROM company_dim INNER JOIN job_postings_fact
ON company_dim.company_id = job_postings_fact.company_id
WHERE job_postings_fact.salary_year_avg IS NOT NULL
GROUP BY 
company_dim.company_id,
company_dim.name
) AS avg_per_comp ON company_dim.company_id = avg_per_comp.company_id
WHERE avg_per_comp.company_avg_salary >
(SELECT AVG(salary_year_avg) FROM job_postings_fact)
--trial 2
--Calculate overall avg
SELECT * 
FROM
--calculate avg per company
(SELECT
company_dim.company_id,
company_dim.name,
AVG(job_postings_fact.salary_year_avg) AS company_avg_salary
FROM company_dim INNER JOIN job_postings_fact
ON company_dim.company_id = job_postings_fact.company_id
WHERE job_postings_fact.salary_year_avg IS NOT NULL
GROUP BY 
company_dim.company_id,
company_dim.name
) AS avg_per_comp
WHERE avg_per_comp.company_avg_salary >
(SELECT AVG(salary_year_avg) FROM job_postings_fact)
--CTE pp
--CTE def
WITH job_diversity AS (
    SELECT
    job_postings_fact.company_id AS company_id,
    COUNT(DISTINCT job_title) AS unique_job_titles
    FROM job_postings_fact
    GROUP BY company_id
    ORDER BY unique_job_titles DESC
    LIMIT 10)
SELECT
company_dim.name,
unique_job_titles
FROM company_dim INNER JOIN job_diversity
ON company_dim.company_id = job_diversity.company_id
--pp2
--CTE to get avg salary per country
WITH country_avg AS
(SELECT
job_postings_fact.job_country AS job_country,
AVG(salary_year_avg) AS country_avg_salary
FROM job_postings_fact INNER JOIN company_dim ON
job_postings_fact.company_id = company_dim.company_id
GROUP BY job_country) --CTE ends here
SELECT
job_postings_fact.job_id,
job_postings_fact.company_id,
job_postings_fact.job_country,
job_postings_fact.salary_year_avg AS salary_year_avg,
EXTRACT(month FROM job_posted_date) AS posted_month,
CASE
WHEN job_postings_fact.salary_year_avg > country_avg.country_avg_salary 
THEN 'Above average'
ELSE 'Below average'
END AS salary_category_by_countries
FROM job_postings_fact INNER JOIN company_dim ON
job_postings_fact.company_id = company_dim.company_id
INNER JOIN country_avg ON job_postings_fact.job_country = country_avg.job_country
WHERE job_postings_fact.salary_year_avg IS NOT NULL
ORDER BY salary_year_avg DESC
--Union pp1
SELECT 
job_id,
job_title,
'With salary info' AS salary_info
FROM job_postings_fact
WHERE salary_hour_avg IS NOT NULL OR salary_year_avg IS NOT NULL
UNION ALL
SELECT
job_id,
job_title,
'Without salary info' AS salary_info
FROM job_postings_fact
WHERE salary_hour_avg IS NULL AND salary_year_avg IS NULL
--pp2-
--pp6 from Date function lesson to create tables needed to use in this one
--january jobs
CREATE TABLE january_jobs AS
    SELECT *
    FROM job_postings_fact
    WHERE EXTRACT(MONTH FROM job_posted_date) = 1;

CREATE TABLE february_jobs AS
    SELECT * 
    FROM job_postings_fact
    WHERE EXTRACT(MONTH FROM job_posted_date) = 2;

CREATE TABLE march_jobs AS
    SELECT * 
    FROM job_postings_fact
    WHERE EXTRACT(MONTH FROM job_posted_date) = 3;
--back to pp2 union
--My attempt - JOIN, filter, Then Union: repeated code, more prone to mistakes, data bugs --
SELECT 
    jj.job_id AS job_id,
    jj.job_title_short AS job_title,
    jj.job_location AS job_location,
    jj.job_via AS job_via,
    skills_dim.skills AS skill_name,
    skills_dim.type AS skill_type
FROM january_jobs AS jj LEFT JOIN skills_job_dim
ON jj.job_id = skills_job_dim.job_id
LEFT JOIN skills_dim ON
skills_job_dim.skill_id = skills_dim.skill_id
WHERE jj.salary_year_avg > 70000

UNION ALL

SELECT 
    february_jobs.job_id AS job_id,
    february_jobs.job_title_short AS job_title,
    february_jobs.job_location AS job_location,
    february_jobs.job_via AS job_via,
    skills_dim.skills AS skill_name,
    skills_dim.type AS skill_type
FROM february_jobs
LEFT JOIN skills_job_dim
    ON february_jobs.job_id = skills_job_dim.job_id
LEFT JOIN skills_dim
    ON skills_job_dim.skill_id = skills_dim.skill_id
WHERE february_jobs.salary_year_avg > 70000

UNION ALL

SELECT 
    march_jobs.job_id AS job_id,
    march_jobs.job_title_short AS job_title,
    march_jobs.job_location AS job_location,
    march_jobs.job_via AS job_via,
    skills_dim.skills AS skill_name,
    skills_dim.type AS skill_type
FROM march_jobs
LEFT JOIN skills_job_dim
    ON march_jobs.job_id = skills_job_dim.job_id
LEFT JOIN skills_dim
    ON skills_job_dim.skill_id = skills_dim.skill_id
WHERE march_jobs.salary_year_avg > 70000
--Better query: Union raw data first -> then Join, then filter
SELECT
    job_postings_q1.job_id,
    job_postings_q1.job_title_short,
    job_postings_q1.job_location,
    job_postings_q1.job_via,
    job_postings_q1.salary_year_avg,
    skills_dim.skills,
    skills_dim.type
FROM
-- Get job postings from the first quarter of 2023
    (
    SELECT *
    FROM january_jobs
    UNION ALL
    SELECT *
    FROM february_jobs
    UNION ALL
    SELECT *
    FROM march_jobs
    ) as job_postings_q1
LEFT JOIN skills_job_dim ON job_postings_q1.job_id = skills_job_dim.job_id
LEFT JOIN skills_dim ON skills_job_dim.skill_id = skills_dim.skill_id
WHERE
    job_postings_q1.salary_year_avg > 70000
ORDER BY
    job_postings_q1.job_id;

--pp3: analyze monthly demand for skills
SELECT
    skills_dim.skills AS skill,
    EXTRACT(month FROM job_q1.job_posted_date) AS month,
    EXTRACT(year FROM job_q1.job_posted_date) AS year,
    COUNT(job_q1.job_id) AS job_count
FROM
    (SELECT * FROM january_jobs
    UNION ALL
    SELECT * FROM february_jobs
    UNION ALL
    SELECT * FROM march_jobs) AS job_q1

    LEFT JOIN skills_job_dim
        ON job_q1.job_id = skills_job_dim.job_id
    LEFT JOIN skills_dim
        ON skills_job_dim.skill_id = skills_dim.skill_id

GROUP BY 
skills,
month,
year
/* problem with this query: 
1️⃣ SELECT * (big red flag in analytics)
You only need:
job_id
job_posted_date
But you pulled everything
📉 This:
wastes memory
slows queries
makes bugs harder to detect
2️⃣ LEFT JOIN inflates counts
Jobs without skills still appear
skills can be NULL
COUNT(job_id) still counts them
👉 This can silently overcount jobs */

SELECT
    s.skills AS skill,
    EXTRACT(YEAR FROM j.job_posted_date) AS year,
    EXTRACT(MONTH FROM j.job_posted_date) AS month,
    COUNT(j.job_id) AS job_count
FROM (
    SELECT job_id, job_posted_date FROM january_jobs
    UNION ALL
    SELECT job_id, job_posted_date FROM february_jobs
    UNION ALL
    SELECT job_id, job_posted_date FROM march_jobs
) j
INNER JOIN skills_job_dim sj ON j.job_id = sj.job_id
INNER JOIN skills_dim s ON sj.skill_id = s.skill_id
GROUP BY s.skills, year, month;


