-- Stage 4: databases for the CDC lab.
-- raw  = what landed from Kafka (little cleaning)
-- Later stages add staging / marts via dbt.

CREATE DATABASE IF NOT EXISTS raw;
