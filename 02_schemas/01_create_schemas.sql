-- =====================================================
-- E-Commerce Data Platform - Schema Creation
-- =====================================================
-- This script creates all necessary schemas for the production e-commerce platform
-- Run this script as SYSADMIN

-- Set context
USE ROLE ECOMMERCE_SYSADMIN;
USE DATABASE ECOMMERCE_DB;

-- =====================================================
-- CREATE PRODUCTION SCHEMAS
-- =====================================================

-- External schema for raw data ingestion
CREATE SCHEMA IF NOT EXISTS EXT
    WITH MANAGED ACCESS
    COMMENT = 'External data layer for raw data ingestion from various sources';

-- Staging schema for data validation and initial processing
CREATE SCHEMA IF NOT EXISTS STG
    WITH MANAGED ACCESS
    COMMENT = 'Staging layer for data validation, cleaning, and initial processing';

-- Data Warehouse schema for core business logic
CREATE SCHEMA IF NOT EXISTS DWH
    WITH MANAGED ACCESS
    COMMENT = 'Data warehouse layer with dimensional modeling and business logic';

-- Management schema for operational metrics and reporting
CREATE SCHEMA IF NOT EXISTS MGMT
    WITH MANAGED ACCESS
    COMMENT = 'Management layer for operational metrics, reporting, and monitoring';

-- Data Quality schema for quality monitoring and testing
CREATE SCHEMA IF NOT EXISTS DQ
    WITH MANAGED ACCESS
    COMMENT = 'Data quality layer for monitoring, testing, and quality metrics';

-- Orchestration schema for pipeline management
CREATE SCHEMA IF NOT EXISTS ORCHESTRATION
    WITH MANAGED ACCESS
    COMMENT = 'Orchestration layer for pipeline tasks, schedules, and dependencies';

-- Analytics schema for business intelligence
CREATE SCHEMA IF NOT EXISTS ANALYTICS
    WITH MANAGED ACCESS
    COMMENT = 'Analytics layer for business intelligence, dashboards, and reporting';

-- Audit schema for compliance and audit logging
CREATE SCHEMA IF NOT EXISTS AUDIT
    WITH MANAGED ACCESS
    COMMENT = 'Audit layer for compliance logging and security monitoring';

-- =====================================================
-- CREATE DEVELOPMENT SCHEMAS
-- =====================================================

USE DATABASE ECOMMERCE_DEV_DB;

-- Development schemas (mirror of production)
CREATE SCHEMA IF NOT EXISTS EXT
    WITH MANAGED ACCESS
    COMMENT = 'Development external data layer';

CREATE SCHEMA IF NOT EXISTS STG
    WITH MANAGED ACCESS
    COMMENT = 'Development staging layer';

CREATE SCHEMA IF NOT EXISTS DWH
    WITH MANAGED ACCESS
    COMMENT = 'Development data warehouse layer';

CREATE SCHEMA IF NOT EXISTS MGMT
    WITH MANAGED ACCESS
    COMMENT = 'Development management layer';

CREATE SCHEMA IF NOT EXISTS DQ
    WITH MANAGED ACCESS
    COMMENT = 'Development data quality layer';

CREATE SCHEMA IF NOT EXISTS ORCHESTRATION
    WITH MANAGED ACCESS
    COMMENT = 'Development orchestration layer';

CREATE SCHEMA IF NOT EXISTS ANALYTICS
    WITH MANAGED ACCESS
    COMMENT = 'Development analytics layer';

CREATE SCHEMA IF NOT EXISTS AUDIT
    WITH MANAGED ACCESS
    COMMENT = 'Development audit layer';

-- =====================================================
-- CREATE TESTING SCHEMAS
-- =====================================================

USE DATABASE ECOMMERCE_TEST_DB;

-- Testing schemas (mirror of production)
CREATE SCHEMA IF NOT EXISTS EXT
    WITH MANAGED ACCESS
    COMMENT = 'Testing external data layer';

CREATE SCHEMA IF NOT EXISTS STG
    WITH MANAGED ACCESS
    COMMENT = 'Testing staging layer';

CREATE SCHEMA IF NOT EXISTS DWH
    WITH MANAGED ACCESS
    COMMENT = 'Testing data warehouse layer';

CREATE SCHEMA IF NOT EXISTS MGMT
    WITH MANAGED ACCESS
    COMMENT = 'Testing management layer';

CREATE SCHEMA IF NOT EXISTS DQ
    WITH MANAGED ACCESS
    COMMENT = 'Testing data quality layer';

CREATE SCHEMA IF NOT EXISTS ORCHESTRATION
    WITH MANAGED ACCESS
    COMMENT = 'Testing orchestration layer';

CREATE SCHEMA IF NOT EXISTS ANALYTICS
    WITH MANAGED ACCESS
    COMMENT = 'Testing analytics layer';

CREATE SCHEMA IF NOT EXISTS AUDIT
    WITH MANAGED ACCESS
    COMMENT = 'Testing audit layer';

-- =====================================================
-- CREATE SCHEMA DOCUMENTATION
-- =====================================================

USE DATABASE ECOMMERCE_SHARED_DB;
USE SCHEMA CONFIG;

-- Create schema documentation table
CREATE OR REPLACE TABLE SCHEMA_DOCUMENTATION (
    SCHEMA_NAME STRING,
    DATABASE_NAME STRING,
    SCHEMA_PURPOSE STRING,
    DATA_SOURCES ARRAY,
    DATA_CONSUMERS ARRAY,
    RETENTION_POLICY STRING,
    SECURITY_LEVEL STRING,
    CREATED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    UPDATED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    PRIMARY KEY (SCHEMA_NAME, DATABASE_NAME)
);

-- Insert schema documentation
INSERT INTO SCHEMA_DOCUMENTATION (
    SCHEMA_NAME, 
    DATABASE_NAME, 
    SCHEMA_PURPOSE, 
    DATA_SOURCES, 
    DATA_CONSUMERS, 
    RETENTION_POLICY, 
    SECURITY_LEVEL
) VALUES
-- Production schemas
('EXT', 'ECOMMERCE_DB', 'Raw data ingestion from external sources',
 ARRAY_CONSTRUCT('CSV files', 'JSON files', 'API endpoints', 'Database exports'),
 ARRAY_CONSTRUCT('STG schema'),
 '90 days',
 'HIGH'),

('STG', 'ECOMMERCE_DB', 'Data validation, cleaning, and initial processing',
 ARRAY_CONSTRUCT('EXT schema'),
 ARRAY_CONSTRUCT('DWH schema'),
 '30 days',
 'HIGH'),

('DWH', 'ECOMMERCE_DB', 'Core business logic and dimensional modeling',
 ARRAY_CONSTRUCT('STG schema'),
 ARRAY_CONSTRUCT('MGMT schema', 'ANALYTICS schema'),
 '365 days',
 'MEDIUM'),

('MGMT', 'ECOMMERCE_DB', 'Operational metrics, reporting, and monitoring',
 ARRAY_CONSTRUCT('DWH schema', 'ORCHESTRATION schema'),
 ARRAY_CONSTRUCT('Business users', 'Operations team'),
 '90 days',
 'LOW'),

('DQ', 'ECOMMERCE_DB', 'Data quality monitoring and testing',
 ARRAY_CONSTRUCT('All schemas'),
 ARRAY_CONSTRUCT('Data quality team', 'Operations team'),
 '90 days',
 'HIGH'),

('ORCHESTRATION', 'ECOMMERCE_DB', 'Pipeline tasks, schedules, and dependencies',
 ARRAY_CONSTRUCT('Configuration'),
 ARRAY_CONSTRUCT('All schemas'),
 '90 days',
 'HIGH'),

('ANALYTICS', 'ECOMMERCE_DB', 'Business intelligence and reporting',
 ARRAY_CONSTRUCT('DWH schema'),
 ARRAY_CONSTRUCT('Data analysts', 'Business users'),
 '365 days',
 'LOW'),

('AUDIT', 'ECOMMERCE_DB', 'Compliance logging and security monitoring',
 ARRAY_CONSTRUCT('All schemas'),
 ARRAY_CONSTRUCT('Auditors', 'Security team'),
 '7 years',
 'HIGH'),

-- Development schemas
('EXT', 'ECOMMERCE_DEV_DB', 'Development external data layer',
 ARRAY_CONSTRUCT('Test data files', 'Mock APIs'),
 ARRAY_CONSTRUCT('STG schema'),
 '30 days',
 'MEDIUM'),

('STG', 'ECOMMERCE_DEV_DB', 'Development staging layer',
 ARRAY_CONSTRUCT('EXT schema'),
 ARRAY_CONSTRUCT('DWH schema'),
 '15 days',
 'MEDIUM'),

('DWH', 'ECOMMERCE_DEV_DB', 'Development data warehouse layer',
 ARRAY_CONSTRUCT('STG schema'),
 ARRAY_CONSTRUCT('MGMT schema', 'ANALYTICS schema'),
 '30 days',
 'MEDIUM'),

('MGMT', 'ECOMMERCE_DEV_DB', 'Development management layer',
 ARRAY_CONSTRUCT('DWH schema'),
 ARRAY_CONSTRUCT('Developers'),
 '15 days',
 'LOW'),

('DQ', 'ECOMMERCE_DEV_DB', 'Development data quality layer',
 ARRAY_CONSTRUCT('All schemas'),
 ARRAY_CONSTRUCT('Developers'),
 '15 days',
 'MEDIUM'),

('ORCHESTRATION', 'ECOMMERCE_DEV_DB', 'Development orchestration layer',
 ARRAY_CONSTRUCT('Configuration'),
 ARRAY_CONSTRUCT('All schemas'),
 '15 days',
 'MEDIUM'),

('ANALYTICS', 'ECOMMERCE_DEV_DB', 'Development analytics layer',
 ARRAY_CONSTRUCT('DWH schema'),
 ARRAY_CONSTRUCT('Developers'),
 '30 days',
 'LOW'),

('AUDIT', 'ECOMMERCE_DEV_DB', 'Development audit layer',
 ARRAY_CONSTRUCT('All schemas'),
 ARRAY_CONSTRUCT('Developers'),
 '30 days',
 'MEDIUM'),

-- Testing schemas
('EXT', 'ECOMMERCE_TEST_DB', 'Testing external data layer',
 ARRAY_CONSTRUCT('Test data files', 'Mock APIs'),
 ARRAY_CONSTRUCT('STG schema'),
 '7 days',
 'MEDIUM'),

('STG', 'ECOMMERCE_TEST_DB', 'Testing staging layer',
 ARRAY_CONSTRUCT('EXT schema'),
 ARRAY_CONSTRUCT('DWH schema'),
 '7 days',
 'MEDIUM'),

('DWH', 'ECOMMERCE_TEST_DB', 'Testing data warehouse layer',
 ARRAY_CONSTRUCT('STG schema'),
 ARRAY_CONSTRUCT('MGMT schema', 'ANALYTICS schema'),
 '7 days',
 'MEDIUM'),

('MGMT', 'ECOMMERCE_TEST_DB', 'Testing management layer',
 ARRAY_CONSTRUCT('DWH schema'),
 ARRAY_CONSTRUCT('Testers'),
 '7 days',
 'LOW'),

('DQ', 'ECOMMERCE_TEST_DB', 'Testing data quality layer',
 ARRAY_CONSTRUCT('All schemas'),
 ARRAY_CONSTRUCT('Testers'),
 '7 days',
 'MEDIUM'),

('ORCHESTRATION', 'ECOMMERCE_TEST_DB', 'Testing orchestration layer',
 ARRAY_CONSTRUCT('Configuration'),
 ARRAY_CONSTRUCT('All schemas'),
 '7 days',
 'MEDIUM'),

('ANALYTICS', 'ECOMMERCE_TEST_DB', 'Testing analytics layer',
 ARRAY_CONSTRUCT('DWH schema'),
 ARRAY_CONSTRUCT('Testers'),
 '7 days',
 'LOW'),

('AUDIT', 'ECOMMERCE_TEST_DB', 'Testing audit layer',
 ARRAY_CONSTRUCT('All schemas'),
 ARRAY_CONSTRUCT('Testers'),
 '7 days',
 'MEDIUM');

-- =====================================================
-- CREATE SCHEMA METADATA VIEWS
-- =====================================================

USE DATABASE ECOMMERCE_DB;
USE SCHEMA MGMT;

-- Create view for schema inventory
CREATE OR REPLACE VIEW SCHEMA_INVENTORY AS
SELECT 
    DATABASE_NAME,
    SCHEMA_NAME,
    SCHEMA_PURPOSE,
    DATA_SOURCES,
    DATA_CONSUMERS,
    RETENTION_POLICY,
    SECURITY_LEVEL,
    CREATED_AT,
    UPDATED_AT
FROM ECOMMERCE_SHARED_DB.CONFIG.SCHEMA_DOCUMENTATION
ORDER BY DATABASE_NAME, SCHEMA_NAME;

-- Create view for schema lineage
CREATE OR REPLACE VIEW SCHEMA_LINEAGE AS
WITH SCHEMA_RELATIONSHIPS AS (
    SELECT 
        SCHEMA_NAME,
        DATABASE_NAME,
        DATA_SOURCES,
        DATA_CONSUMERS
    FROM ECOMMERCE_SHARED_DB.CONFIG.SCHEMA_DOCUMENTATION
    WHERE DATABASE_NAME = 'ECOMMERCE_DB'
)
SELECT 
    sr1.SCHEMA_NAME AS SOURCE_SCHEMA,
    sr2.SCHEMA_NAME AS TARGET_SCHEMA,
    sr1.SCHEMA_PURPOSE AS SOURCE_PURPOSE,
    sr2.SCHEMA_PURPOSE AS TARGET_PURPOSE,
    'DATA_FLOW' AS RELATIONSHIP_TYPE
FROM SCHEMA_RELATIONSHIPS sr1
JOIN SCHEMA_RELATIONSHIPS sr2 
    ON ARRAY_CONTAINS(sr1.SCHEMA_NAME, sr2.DATA_SOURCES)
WHERE sr1.DATABASE_NAME = sr2.DATABASE_NAME
ORDER BY sr1.SCHEMA_NAME, sr2.SCHEMA_NAME;

-- =====================================================
-- CREATE SCHEMA UTILITY FUNCTIONS
-- =====================================================

USE DATABASE ECOMMERCE_SHARED_DB;
USE SCHEMA UTILS;

-- Function to get schema information
CREATE OR REPLACE FUNCTION GET_SCHEMA_INFO(SCHEMA_NAME STRING, DATABASE_NAME STRING DEFAULT 'ECOMMERCE_DB')
RETURNS OBJECT
AS
$$
SELECT OBJECT_CONSTRUCT(
    'schema_name', SCHEMA_NAME,
    'database_name', DATABASE_NAME,
    'purpose', SCHEMA_PURPOSE,
    'data_sources', DATA_SOURCES,
    'data_consumers', DATA_CONSUMERS,
    'retention_policy', RETENTION_POLICY,
    'security_level', SECURITY_LEVEL
)
FROM ECOMMERCE_SHARED_DB.CONFIG.SCHEMA_DOCUMENTATION
WHERE SCHEMA_DOCUMENTATION.SCHEMA_NAME = SCHEMA_NAME
AND SCHEMA_DOCUMENTATION.DATABASE_NAME = DATABASE_NAME
$$;

-- Function to get downstream schemas
CREATE OR REPLACE FUNCTION GET_DOWNSTREAM_SCHEMAS(SCHEMA_NAME STRING, DATABASE_NAME STRING DEFAULT 'ECOMMERCE_DB')
RETURNS ARRAY
AS
$$
SELECT DATA_CONSUMERS
FROM ECOMMERCE_SHARED_DB.CONFIG.SCHEMA_DOCUMENTATION
WHERE SCHEMA_DOCUMENTATION.SCHEMA_NAME = SCHEMA_NAME
AND SCHEMA_DOCUMENTATION.DATABASE_NAME = DATABASE_NAME
$$;

-- Function to get upstream schemas
CREATE OR REPLACE FUNCTION GET_UPSTREAM_SCHEMAS(SCHEMA_NAME STRING, DATABASE_NAME STRING DEFAULT 'ECOMMERCE_DB')
RETURNS ARRAY
AS
$$
SELECT DATA_SOURCES
FROM ECOMMERCE_SHARED_DB.CONFIG.SCHEMA_DOCUMENTATION
WHERE SCHEMA_DOCUMENTATION.SCHEMA_NAME = SCHEMA_NAME
AND SCHEMA_DOCUMENTATION.DATABASE_NAME = DATABASE_NAME
$$;

-- =====================================================
-- CREATE SCHEMA MONITORING
-- =====================================================

USE DATABASE ECOMMERCE_DB;
USE SCHEMA MGMT;

-- Create table to track schema changes
CREATE OR REPLACE TABLE SCHEMA_CHANGE_LOG (
    CHANGE_ID STRING DEFAULT UUID_STRING(),
    SCHEMA_NAME STRING,
    CHANGE_TYPE STRING,
    CHANGE_DESCRIPTION STRING,
    EXECUTED_BY STRING DEFAULT CURRENT_USER(),
    EXECUTED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    ENVIRONMENT STRING DEFAULT ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
);

-- Create view for schema change history
CREATE OR REPLACE VIEW SCHEMA_CHANGE_HISTORY AS
SELECT 
    CHANGE_ID,
    SCHEMA_NAME,
    CHANGE_TYPE,
    CHANGE_DESCRIPTION,
    EXECUTED_BY,
    EXECUTED_AT,
    ENVIRONMENT,
    DATEDIFF('HOUR', EXECUTED_AT, CURRENT_TIMESTAMP()) AS HOURS_AGO
FROM SCHEMA_CHANGE_LOG
ORDER BY EXECUTED_AT DESC;

-- =====================================================
-- CREATE SCHEMA VALIDATION PROCEDURES
-- =====================================================

-- Procedure to validate schema structure
CREATE OR REPLACE PROCEDURE VALIDATE_SCHEMA_STRUCTURE(SCHEMA_NAME STRING)
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
    VALIDATION_RESULT STRING;
    SCHEMA_EXISTS BOOLEAN;
BEGIN
    -- Check if schema exists
    SELECT COUNT(*) > 0 INTO SCHEMA_EXISTS
    FROM INFORMATION_SCHEMA.SCHEMATA
    WHERE SCHEMA_NAME = VALIDATE_SCHEMA_STRUCTURE.SCHEMA_NAME
    AND CATALOG_NAME = CURRENT_DATABASE();
    
    IF NOT SCHEMA_EXISTS THEN
        VALIDATION_RESULT := 'Schema ' || SCHEMA_NAME || ' does not exist';
    ELSE
        VALIDATION_RESULT := 'Schema ' || SCHEMA_NAME || ' structure is valid';
    END IF;
    
    -- Log validation
    INSERT INTO SCHEMA_CHANGE_LOG (SCHEMA_NAME, CHANGE_TYPE, CHANGE_DESCRIPTION)
    VALUES (SCHEMA_NAME, 'VALIDATION', VALIDATION_RESULT);
    
    RETURN VALIDATION_RESULT;
END;
$$;

-- Success message
SELECT 'Schema creation completed successfully!' AS STATUS;
