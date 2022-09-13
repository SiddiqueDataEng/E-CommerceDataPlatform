-- =====================================================
-- E-Commerce Data Platform - Environment Setup
-- =====================================================
-- This script sets up the foundational environment for the production e-commerce data platform
-- Run this script as ACCOUNTADMIN

-- Set context
USE ROLE ACCOUNTADMIN;

-- Create the main database for the e-commerce platform
CREATE DATABASE IF NOT EXISTS ECOMMERCE_DB
    DATA_RETENTION_TIME_IN_DAYS = 90
    COMMENT = 'Production E-Commerce Data Platform Database';

-- Create development and testing databases
CREATE DATABASE IF NOT EXISTS ECOMMERCE_DEV_DB
    DATA_RETENTION_TIME_IN_DAYS = 30
    COMMENT = 'Development Environment for E-Commerce Platform';

CREATE DATABASE IF NOT EXISTS ECOMMERCE_TEST_DB
    DATA_RETENTION_TIME_IN_DAYS = 30
    COMMENT = 'Testing Environment for E-Commerce Platform';

-- Create shared database for common utilities and configurations
CREATE DATABASE IF NOT EXISTS ECOMMERCE_SHARED_DB
    DATA_RETENTION_TIME_IN_DAYS = 365
    COMMENT = 'Shared utilities and configurations for E-Commerce Platform';

-- Set up resource monitors for cost control
CREATE RESOURCE MONITOR IF NOT EXISTS ECOMMERCE_MONITOR
    WITH CREDIT_QUOTA = 1000
    TRIGGERS 
        ON 75 PERCENT DO NOTIFY
        ON 90 PERCENT DO NOTIFY
        ON 100 PERCENT DO SUSPEND;

-- Create notification integration for alerts
CREATE NOTIFICATION INTEGRATION IF NOT EXISTS ECOMMERCE_EMAIL_INT
    TYPE = EMAIL
    ENABLED = TRUE
    ALLOWED_RECIPIENTS = ('admin@company.com', 'data-team@company.com')
    COMMENT = 'Email notifications for E-Commerce platform alerts';

-- Create storage integration for external data sources (if using S3, Azure, GCS)
-- Uncomment and configure based on your cloud provider
/*
CREATE STORAGE INTEGRATION IF NOT EXISTS ECOMMERCE_S3_INT
    TYPE = EXTERNAL_STAGE
    STORAGE_PROVIDER = S3
    ENABLED = TRUE
    STORAGE_AWS_ROLE_ARN = 'arn:aws:iam::123456789012:role/snowflake-s3-role'
    STORAGE_ALLOWED_LOCATIONS = ('s3://ecommerce-data-bucket/')
    COMMENT = 'S3 integration for E-Commerce data ingestion';
*/

-- Create API integration for external APIs
CREATE API INTEGRATION IF NOT EXISTS ECOMMERCE_API_INT
    API_PROVIDER = CUSTOM_API
    API_ALLOWED_PREFIXES = ('https://api.ecommerce.com', 'https://webhooks.ecommerce.com')
    ENABLED = TRUE
    COMMENT = 'API integration for E-Commerce external services';

-- Grant usage on databases to account admin
GRANT USAGE ON DATABASE ECOMMERCE_DB TO ROLE ACCOUNTADMIN;
GRANT USAGE ON DATABASE ECOMMERCE_DEV_DB TO ROLE ACCOUNTADMIN;
GRANT USAGE ON DATABASE ECOMMERCE_TEST_DB TO ROLE ACCOUNTADMIN;
GRANT USAGE ON DATABASE ECOMMERCE_SHARED_DB TO ROLE ACCOUNTADMIN;

-- Grant usage on resource monitor
GRANT MONITOR ON RESOURCE MONITOR ECOMMERCE_MONITOR TO ROLE ACCOUNTADMIN;

-- Grant usage on integrations
GRANT USAGE ON INTEGRATION ECOMMERCE_EMAIL_INT TO ROLE ACCOUNTADMIN;
-- GRANT USAGE ON INTEGRATION ECOMMERCE_S3_INT TO ROLE ACCOUNTADMIN;
GRANT USAGE ON INTEGRATION ECOMMERCE_API_INT TO ROLE ACCOUNTADMIN;

-- Create initial schemas in shared database for common utilities
USE DATABASE ECOMMERCE_SHARED_DB;

CREATE SCHEMA IF NOT EXISTS UTILS
    WITH MANAGED ACCESS
    COMMENT = 'Shared utilities and helper functions';

CREATE SCHEMA IF NOT EXISTS CONFIG
    WITH MANAGED ACCESS
    COMMENT = 'Configuration and metadata management';

-- Create utility functions in shared database
USE SCHEMA ECOMMERCE_SHARED_DB.UTILS;

-- Function to get current environment
CREATE OR REPLACE FUNCTION GET_ENVIRONMENT()
    RETURNS STRING
    AS
    $$
    CASE 
        WHEN CURRENT_DATABASE() = 'ECOMMERCE_DB' THEN 'PRODUCTION'
        WHEN CURRENT_DATABASE() = 'ECOMMERCE_DEV_DB' THEN 'DEVELOPMENT'
        WHEN CURRENT_DATABASE() = 'ECOMMERCE_TEST_DB' THEN 'TESTING'
        ELSE 'UNKNOWN'
    END
    $$;

-- Function to get database name based on environment
CREATE OR REPLACE FUNCTION GET_DATABASE_NAME(ENV STRING)
    RETURNS STRING
    AS
    $$
    CASE UPPER(ENV)
        WHEN 'PRODUCTION' THEN 'ECOMMERCE_DB'
        WHEN 'DEV' OR 'DEVELOPMENT' THEN 'ECOMMERCE_DEV_DB'
        WHEN 'TEST' OR 'TESTING' THEN 'ECOMMERCE_TEST_DB'
        ELSE 'ECOMMERCE_DB'
    END
    $$;

-- Function to log operations
CREATE OR REPLACE PROCEDURE LOG_OPERATION(
    OPERATION_NAME STRING,
    STATUS STRING,
    MESSAGE STRING DEFAULT NULL
)
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
    LOG_ID STRING;
BEGIN
    LOG_ID := UUID_STRING();
    
    -- Insert into operational logs (table will be created in monitoring schema)
    INSERT INTO ECOMMERCE_DB.MGMT.OPERATIONAL_LOGS (
        LOG_ID,
        OPERATION_NAME,
        STATUS,
        MESSAGE,
        EXECUTED_BY,
        EXECUTED_AT,
        ENVIRONMENT
    ) VALUES (
        LOG_ID,
        OPERATION_NAME,
        STATUS,
        MESSAGE,
        CURRENT_USER(),
        CURRENT_TIMESTAMP(),
        GET_ENVIRONMENT()
    );
    
    RETURN LOG_ID;
END;
$$;

-- Create configuration table
USE SCHEMA ECOMMERCE_SHARED_DB.CONFIG;

CREATE OR REPLACE TABLE PIPELINE_CONFIG (
    CONFIG_KEY STRING PRIMARY KEY,
    CONFIG_VALUE STRING,
    CONFIG_TYPE STRING DEFAULT 'STRING',
    DESCRIPTION STRING,
    ENVIRONMENT STRING DEFAULT 'ALL',
    CREATED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    UPDATED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Insert default configurations
INSERT INTO PIPELINE_CONFIG (CONFIG_KEY, CONFIG_VALUE, CONFIG_TYPE, DESCRIPTION, ENVIRONMENT) VALUES
('DATA_RETENTION_DAYS', '90', 'INTEGER', 'Number of days to retain data', 'ALL'),
('WAREHOUSE_SIZE', 'MEDIUM', 'STRING', 'Default warehouse size for processing', 'ALL'),
('MAX_CONCURRENT_TASKS', '5', 'INTEGER', 'Maximum number of concurrent tasks', 'ALL'),
('DATA_QUALITY_THRESHOLD', '0.95', 'DECIMAL', 'Minimum data quality score threshold', 'ALL'),
('ALERT_EMAIL_RECIPIENTS', 'admin@company.com,data-team@company.com', 'STRING', 'Email recipients for alerts', 'ALL'),
('BACKUP_FREQUENCY_HOURS', '24', 'INTEGER', 'Frequency of data backups in hours', 'ALL'),
('MONITORING_INTERVAL_MINUTES', '5', 'INTEGER', 'Interval for monitoring checks in minutes', 'ALL');

-- Create audit table for configuration changes
CREATE OR REPLACE TABLE CONFIG_AUDIT_LOG (
    AUDIT_ID STRING DEFAULT UUID_STRING(),
    CONFIG_KEY STRING,
    OLD_VALUE STRING,
    NEW_VALUE STRING,
    CHANGED_BY STRING DEFAULT CURRENT_USER(),
    CHANGED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    CHANGE_REASON STRING
);

-- Create trigger to audit configuration changes
CREATE OR REPLACE TASK CONFIG_AUDIT_TASK
    WAREHOUSE = ECOMMERCE_WH
    SCHEDULE = '1 MINUTE'
AS
    INSERT INTO CONFIG_AUDIT_LOG (CONFIG_KEY, OLD_VALUE, NEW_VALUE, CHANGE_REASON)
    SELECT 
        CONFIG_KEY,
        LAG(CONFIG_VALUE) OVER (PARTITION BY CONFIG_KEY ORDER BY UPDATED_AT),
        CONFIG_VALUE,
        'Configuration updated'
    FROM PIPELINE_CONFIG
    WHERE UPDATED_AT > DATEADD(MINUTE, -2, CURRENT_TIMESTAMP());

-- Success message
SELECT 'Environment setup completed successfully!' AS STATUS;
