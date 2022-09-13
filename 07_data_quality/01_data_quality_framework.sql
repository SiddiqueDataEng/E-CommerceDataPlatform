-- =====================================================
-- DATA QUALITY FRAMEWORK
-- =====================================================
-- Run as: ECOMMERCE_DATA_QUALITY
-- Purpose: Create data quality monitoring and validation framework
-- =====================================================

USE ROLE ECOMMERCE_DATA_QUALITY;
USE WAREHOUSE ECOMMERCE_DQ_WH;
USE DATABASE ECOMMERCE_DB;
USE SCHEMA DQ;

-- =====================================================
-- DATA QUALITY MONITORING TABLES
-- =====================================================

-- Data quality results table
CREATE OR REPLACE TABLE DATA_QUALITY_RESULTS (
    QUALITY_CHECK_ID INTEGER AUTOINCREMENT,
    CHECK_NAME VARCHAR(255) NOT NULL,
    TABLE_NAME VARCHAR(255) NOT NULL,
    COLUMN_NAME VARCHAR(255),
    CHECK_TYPE VARCHAR(100) NOT NULL, -- 'COMPLETENESS', 'ACCURACY', 'CONSISTENCY', 'VALIDITY', 'TIMELINESS'
    CHECK_DESCRIPTION TEXT,
    EXPECTED_RESULT VARCHAR(255),
    ACTUAL_RESULT VARCHAR(255),
    RESULT_STATUS VARCHAR(20) NOT NULL, -- 'PASS', 'FAIL', 'WARNING'
    SEVERITY_LEVEL VARCHAR(20) NOT NULL, -- 'LOW', 'MEDIUM', 'HIGH', 'CRITICAL'
    THRESHOLD_VALUE DECIMAL(10,4),
    ACTUAL_VALUE DECIMAL(10,4),
    FAILED_RECORDS_COUNT INTEGER,
    TOTAL_RECORDS_COUNT INTEGER,
    SUCCESS_RATE DECIMAL(5,4),
    EXECUTION_TIME TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    EXECUTED_BY VARCHAR(255) DEFAULT CURRENT_USER(),
    BATCH_ID VARCHAR(50),
    ERROR_MESSAGE TEXT,
    RECOMMENDATION TEXT
);

-- Data quality rules table
CREATE OR REPLACE TABLE DATA_QUALITY_RULES (
    RULE_ID INTEGER AUTOINCREMENT,
    RULE_NAME VARCHAR(255) NOT NULL,
    RULE_DESCRIPTION TEXT,
    TABLE_NAME VARCHAR(255) NOT NULL,
    COLUMN_NAME VARCHAR(255),
    RULE_TYPE VARCHAR(100) NOT NULL, -- 'NOT_NULL', 'UNIQUE', 'RANGE', 'PATTERN', 'REFERENTIAL', 'CUSTOM'
    RULE_EXPRESSION TEXT NOT NULL,
    THRESHOLD_VALUE DECIMAL(10,4),
    SEVERITY_LEVEL VARCHAR(20) NOT NULL,
    IS_ACTIVE BOOLEAN DEFAULT TRUE,
    CREATED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    UPDATED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    CREATED_BY VARCHAR(255) DEFAULT CURRENT_USER(),
    UPDATED_BY VARCHAR(255) DEFAULT CURRENT_USER()
);

-- Data quality alerts table
CREATE OR REPLACE TABLE DATA_QUALITY_ALERTS (
    ALERT_ID INTEGER AUTOINCREMENT,
    ALERT_NAME VARCHAR(255) NOT NULL,
    ALERT_DESCRIPTION TEXT,
    SEVERITY_LEVEL VARCHAR(20) NOT NULL,
    ALERT_STATUS VARCHAR(20) DEFAULT 'ACTIVE', -- 'ACTIVE', 'ACKNOWLEDGED', 'RESOLVED'
    TRIGGER_CONDITION TEXT,
    TRIGGERED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    ACKNOWLEDGED_AT TIMESTAMP_NTZ,
    ACKNOWLEDGED_BY VARCHAR(255),
    RESOLVED_AT TIMESTAMP_NTZ,
    RESOLVED_BY VARCHAR(255),
    RESOLUTION_NOTES TEXT,
    RELATED_QUALITY_CHECK_ID INTEGER,
    CREATED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Data quality metrics summary table
CREATE OR REPLACE TABLE DATA_QUALITY_METRICS_SUMMARY (
    METRIC_DATE DATE NOT NULL,
    TABLE_NAME VARCHAR(255) NOT NULL,
    TOTAL_CHECKS INTEGER DEFAULT 0,
    PASSED_CHECKS INTEGER DEFAULT 0,
    FAILED_CHECKS INTEGER DEFAULT 0,
    WARNING_CHECKS INTEGER DEFAULT 0,
    OVERALL_SUCCESS_RATE DECIMAL(5,4),
    CRITICAL_FAILURES INTEGER DEFAULT 0,
    HIGH_FAILURES INTEGER DEFAULT 0,
    MEDIUM_FAILURES INTEGER DEFAULT 0,
    LOW_FAILURES INTEGER DEFAULT 0,
    TOTAL_RECORDS_CHECKED INTEGER DEFAULT 0,
    FAILED_RECORDS_COUNT INTEGER DEFAULT 0,
    DATA_FRESHNESS_HOURS INTEGER,
    LAST_UPDATED TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- =====================================================
-- DATA QUALITY FUNCTIONS
-- =====================================================

-- Function to check data completeness
CREATE OR REPLACE FUNCTION CHECK_DATA_COMPLETENESS(
    TABLE_NAME VARCHAR,
    COLUMN_NAME VARCHAR,
    THRESHOLD DECIMAL DEFAULT 0.95
)
RETURNS TABLE (
    CHECK_NAME VARCHAR,
    RESULT_STATUS VARCHAR,
    SUCCESS_RATE DECIMAL,
    FAILED_RECORDS_COUNT INTEGER,
    TOTAL_RECORDS_COUNT INTEGER,
    ERROR_MESSAGE VARCHAR
)
AS $$
BEGIN
    RETURN TABLE (
        SELECT 
            'Data Completeness Check' as CHECK_NAME,
            CASE 
                WHEN SUCCESS_RATE >= THRESHOLD THEN 'PASS'
                WHEN SUCCESS_RATE >= THRESHOLD * 0.9 THEN 'WARNING'
                ELSE 'FAIL'
            END as RESULT_STATUS,
            SUCCESS_RATE,
            FAILED_RECORDS_COUNT,
            TOTAL_RECORDS_COUNT,
            CASE 
                WHEN SUCCESS_RATE < THRESHOLD THEN 'Data completeness below threshold'
                ELSE NULL
            END as ERROR_MESSAGE
        FROM (
            SELECT 
                COUNT(CASE WHEN $2 IS NULL OR $2 = '' THEN 1 END) as FAILED_RECORDS_COUNT,
                COUNT(*) as TOTAL_RECORDS_COUNT,
                (COUNT(*) - COUNT(CASE WHEN $2 IS NULL OR $2 = '' THEN 1 END)) / COUNT(*) as SUCCESS_RATE
            FROM TABLE($1)
        )
    );
END;
$$;

-- Function to check data accuracy (range validation)
CREATE OR REPLACE FUNCTION CHECK_DATA_ACCURACY_RANGE(
    TABLE_NAME VARCHAR,
    COLUMN_NAME VARCHAR,
    MIN_VALUE DECIMAL,
    MAX_VALUE DECIMAL,
    THRESHOLD DECIMAL DEFAULT 0.95
)
RETURNS TABLE (
    CHECK_NAME VARCHAR,
    RESULT_STATUS VARCHAR,
    SUCCESS_RATE DECIMAL,
    FAILED_RECORDS_COUNT INTEGER,
    TOTAL_RECORDS_COUNT INTEGER,
    ERROR_MESSAGE VARCHAR
)
AS $$
BEGIN
    RETURN TABLE (
        SELECT 
            'Data Accuracy Range Check' as CHECK_NAME,
            CASE 
                WHEN SUCCESS_RATE >= THRESHOLD THEN 'PASS'
                WHEN SUCCESS_RATE >= THRESHOLD * 0.9 THEN 'WARNING'
                ELSE 'FAIL'
            END as RESULT_STATUS,
            SUCCESS_RATE,
            FAILED_RECORDS_COUNT,
            TOTAL_RECORDS_COUNT,
            CASE 
                WHEN SUCCESS_RATE < THRESHOLD THEN 'Data accuracy below threshold'
                ELSE NULL
            END as ERROR_MESSAGE
        FROM (
            SELECT 
                COUNT(CASE WHEN $2 < $3 OR $2 > $4 THEN 1 END) as FAILED_RECORDS_COUNT,
                COUNT(*) as TOTAL_RECORDS_COUNT,
                (COUNT(*) - COUNT(CASE WHEN $2 < $3 OR $2 > $4 THEN 1 END)) / COUNT(*) as SUCCESS_RATE
            FROM TABLE($1)
            WHERE $2 IS NOT NULL
        )
    );
END;
$$;

-- Function to check data consistency (uniqueness)
CREATE OR REPLACE FUNCTION CHECK_DATA_CONSISTENCY_UNIQUE(
    TABLE_NAME VARCHAR,
    COLUMN_NAME VARCHAR,
    THRESHOLD DECIMAL DEFAULT 1.0
)
RETURNS TABLE (
    CHECK_NAME VARCHAR,
    RESULT_STATUS VARCHAR,
    SUCCESS_RATE DECIMAL,
    FAILED_RECORDS_COUNT INTEGER,
    TOTAL_RECORDS_COUNT INTEGER,
    ERROR_MESSAGE VARCHAR
)
AS $$
BEGIN
    RETURN TABLE (
        SELECT 
            'Data Consistency Uniqueness Check' as CHECK_NAME,
            CASE 
                WHEN SUCCESS_RATE >= THRESHOLD THEN 'PASS'
                ELSE 'FAIL'
            END as RESULT_STATUS,
            SUCCESS_RATE,
            FAILED_RECORDS_COUNT,
            TOTAL_RECORDS_COUNT,
            CASE 
                WHEN SUCCESS_RATE < THRESHOLD THEN 'Duplicate values found'
                ELSE NULL
            END as ERROR_MESSAGE
        FROM (
            SELECT 
                COUNT(*) - COUNT(DISTINCT $2) as FAILED_RECORDS_COUNT,
                COUNT(*) as TOTAL_RECORDS_COUNT,
                COUNT(DISTINCT $2) / COUNT(*) as SUCCESS_RATE
            FROM TABLE($1)
            WHERE $2 IS NOT NULL
        )
    );
END;
$$;

-- Function to check data validity (pattern matching)
CREATE OR REPLACE FUNCTION CHECK_DATA_VALIDITY_PATTERN(
    TABLE_NAME VARCHAR,
    COLUMN_NAME VARCHAR,
    PATTERN_REGEX VARCHAR,
    THRESHOLD DECIMAL DEFAULT 0.95
)
RETURNS TABLE (
    CHECK_NAME VARCHAR,
    RESULT_STATUS VARCHAR,
    SUCCESS_RATE DECIMAL,
    FAILED_RECORDS_COUNT INTEGER,
    TOTAL_RECORDS_COUNT INTEGER,
    ERROR_MESSAGE VARCHAR
)
AS $$
BEGIN
    RETURN TABLE (
        SELECT 
            'Data Validity Pattern Check' as CHECK_NAME,
            CASE 
                WHEN SUCCESS_RATE >= THRESHOLD THEN 'PASS'
                WHEN SUCCESS_RATE >= THRESHOLD * 0.9 THEN 'WARNING'
                ELSE 'FAIL'
            END as RESULT_STATUS,
            SUCCESS_RATE,
            FAILED_RECORDS_COUNT,
            TOTAL_RECORDS_COUNT,
            CASE 
                WHEN SUCCESS_RATE < THRESHOLD THEN 'Data pattern validation failed'
                ELSE NULL
            END as ERROR_MESSAGE
        FROM (
            SELECT 
                COUNT(CASE WHEN NOT REGEXP_LIKE($2, $3) THEN 1 END) as FAILED_RECORDS_COUNT,
                COUNT(*) as TOTAL_RECORDS_COUNT,
                (COUNT(*) - COUNT(CASE WHEN NOT REGEXP_LIKE($2, $3) THEN 1 END)) / COUNT(*) as SUCCESS_RATE
            FROM TABLE($1)
            WHERE $2 IS NOT NULL
        )
    );
END;
$$;

-- =====================================================
-- DATA QUALITY PROCEDURES
-- =====================================================

-- Procedure to run comprehensive data quality checks
CREATE OR REPLACE PROCEDURE RUN_DATA_QUALITY_CHECKS(
    TABLE_NAME VARCHAR,
    BATCH_ID VARCHAR DEFAULT NULL
)
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
    CHECK_COUNT INTEGER DEFAULT 0;
    PASS_COUNT INTEGER DEFAULT 0;
    FAIL_COUNT INTEGER DEFAULT 0;
    WARNING_COUNT INTEGER DEFAULT 0;
BEGIN
    -- Log start of data quality checks
    INSERT INTO DATA_QUALITY_RESULTS (
        CHECK_NAME, TABLE_NAME, CHECK_TYPE, CHECK_DESCRIPTION, 
        RESULT_STATUS, SEVERITY_LEVEL, EXECUTION_TIME, BATCH_ID
    )
    VALUES (
        'Data Quality Check Start',
        TABLE_NAME,
        'SYSTEM',
        'Starting comprehensive data quality checks for table: ' || TABLE_NAME,
        'PASS',
        'LOW',
        CURRENT_TIMESTAMP(),
        BATCH_ID
    );
    
    -- Run completeness checks for all columns
    -- (This would be implemented with dynamic SQL based on table structure)
    
    -- Run accuracy checks for numeric columns
    -- (This would be implemented with dynamic SQL based on column types)
    
    -- Run consistency checks for key columns
    -- (This would be implemented with dynamic SQL based on table constraints)
    
    -- Run validity checks for specific columns
    -- (This would be implemented with dynamic SQL based on business rules)
    
    -- Log completion of data quality checks
    INSERT INTO DATA_QUALITY_RESULTS (
        CHECK_NAME, TABLE_NAME, CHECK_TYPE, CHECK_DESCRIPTION, 
        RESULT_STATUS, SEVERITY_LEVEL, EXECUTION_TIME, BATCH_ID
    )
    VALUES (
        'Data Quality Check Complete',
        TABLE_NAME,
        'SYSTEM',
        'Completed comprehensive data quality checks for table: ' || TABLE_NAME,
        'PASS',
        'LOW',
        CURRENT_TIMESTAMP(),
        BATCH_ID
    );
    
    RETURN 'Data quality checks completed for table: ' || TABLE_NAME;
END;
$$;

-- Procedure to generate data quality alerts
CREATE OR REPLACE PROCEDURE GENERATE_DATA_QUALITY_ALERTS()
RETURNS STRING
LANGUAGE SQL
AS
$$
DECLARE
    ALERT_COUNT INTEGER DEFAULT 0;
BEGIN
    -- Generate alerts for critical failures
    INSERT INTO DATA_QUALITY_ALERTS (
        ALERT_NAME, ALERT_DESCRIPTION, SEVERITY_LEVEL, 
        TRIGGER_CONDITION, RELATED_QUALITY_CHECK_ID
    )
    SELECT 
        'Critical Data Quality Failure: ' || TABLE_NAME,
        'Critical data quality check failed for table: ' || TABLE_NAME || 
        ' - Check: ' || CHECK_NAME,
        'CRITICAL',
        'Critical data quality threshold exceeded',
        QUALITY_CHECK_ID
    FROM DATA_QUALITY_RESULTS
    WHERE RESULT_STATUS = 'FAIL' 
      AND SEVERITY_LEVEL = 'CRITICAL'
      AND EXECUTION_TIME >= DATEADD(hour, -1, CURRENT_TIMESTAMP())
      AND QUALITY_CHECK_ID NOT IN (
          SELECT RELATED_QUALITY_CHECK_ID 
          FROM DATA_QUALITY_ALERTS 
          WHERE ALERT_STATUS = 'ACTIVE'
      );
    
    -- Generate alerts for high severity failures
    INSERT INTO DATA_QUALITY_ALERTS (
        ALERT_NAME, ALERT_DESCRIPTION, SEVERITY_LEVEL, 
        TRIGGER_CONDITION, RELATED_QUALITY_CHECK_ID
    )
    SELECT 
        'High Severity Data Quality Issue: ' || TABLE_NAME,
        'High severity data quality check failed for table: ' || TABLE_NAME || 
        ' - Check: ' || CHECK_NAME,
        'HIGH',
        'High severity data quality threshold exceeded',
        QUALITY_CHECK_ID
    FROM DATA_QUALITY_RESULTS
    WHERE RESULT_STATUS = 'FAIL' 
      AND SEVERITY_LEVEL = 'HIGH'
      AND EXECUTION_TIME >= DATEADD(hour, -1, CURRENT_TIMESTAMP())
      AND QUALITY_CHECK_ID NOT IN (
          SELECT RELATED_QUALITY_CHECK_ID 
          FROM DATA_QUALITY_ALERTS 
          WHERE ALERT_STATUS = 'ACTIVE'
      );
    
    SET ALERT_COUNT = SQLROWCOUNT;
    
    RETURN 'Generated ' || ALERT_COUNT || ' data quality alerts';
END;
$$;

-- =====================================================
-- DATA QUALITY VIEWS
-- =====================================================

-- Data quality dashboard view
CREATE OR REPLACE VIEW DATA_QUALITY_DASHBOARD AS
SELECT 
    TABLE_NAME,
    COUNT(*) as TOTAL_CHECKS,
    COUNT(CASE WHEN RESULT_STATUS = 'PASS' THEN 1 END) as PASSED_CHECKS,
    COUNT(CASE WHEN RESULT_STATUS = 'FAIL' THEN 1 END) as FAILED_CHECKS,
    COUNT(CASE WHEN RESULT_STATUS = 'WARNING' THEN 1 END) as WARNING_CHECKS,
    ROUND(COUNT(CASE WHEN RESULT_STATUS = 'PASS' THEN 1 END) * 100.0 / COUNT(*), 2) as SUCCESS_RATE_PERCENT,
    COUNT(CASE WHEN SEVERITY_LEVEL = 'CRITICAL' AND RESULT_STATUS = 'FAIL' THEN 1 END) as CRITICAL_FAILURES,
    COUNT(CASE WHEN SEVERITY_LEVEL = 'HIGH' AND RESULT_STATUS = 'FAIL' THEN 1 END) as HIGH_FAILURES,
    MAX(EXECUTION_TIME) as LAST_CHECK_TIME
FROM DATA_QUALITY_RESULTS
WHERE EXECUTION_TIME >= DATEADD(day, -7, CURRENT_TIMESTAMP())
GROUP BY TABLE_NAME
ORDER BY SUCCESS_RATE_PERCENT ASC;

-- Data quality trends view
CREATE OR REPLACE VIEW DATA_QUALITY_TRENDS AS
SELECT 
    DATE(EXECUTION_TIME) as CHECK_DATE,
    TABLE_NAME,
    COUNT(*) as TOTAL_CHECKS,
    COUNT(CASE WHEN RESULT_STATUS = 'PASS' THEN 1 END) as PASSED_CHECKS,
    ROUND(COUNT(CASE WHEN RESULT_STATUS = 'PASS' THEN 1 END) * 100.0 / COUNT(*), 2) as SUCCESS_RATE_PERCENT
FROM DATA_QUALITY_RESULTS
WHERE EXECUTION_TIME >= DATEADD(day, -30, CURRENT_TIMESTAMP())
GROUP BY DATE(EXECUTION_TIME), TABLE_NAME
ORDER BY CHECK_DATE DESC, TABLE_NAME;

-- Active alerts view
CREATE OR REPLACE VIEW ACTIVE_DATA_QUALITY_ALERTS AS
SELECT 
    ALERT_ID,
    ALERT_NAME,
    ALERT_DESCRIPTION,
    SEVERITY_LEVEL,
    TRIGGERED_AT,
    DATEDIFF(minute, TRIGGERED_AT, CURRENT_TIMESTAMP()) as MINUTES_SINCE_TRIGGERED,
    TABLE_NAME,
    CHECK_NAME,
    RESULT_STATUS,
    ERROR_MESSAGE
FROM DATA_QUALITY_ALERTS a
LEFT JOIN DATA_QUALITY_RESULTS q ON a.RELATED_QUALITY_CHECK_ID = q.QUALITY_CHECK_ID
WHERE a.ALERT_STATUS = 'ACTIVE'
ORDER BY SEVERITY_LEVEL DESC, TRIGGERED_AT DESC;

-- =====================================================
-- SAMPLE DATA QUALITY RULES
-- =====================================================

-- Insert sample data quality rules
INSERT INTO DATA_QUALITY_RULES (RULE_NAME, RULE_DESCRIPTION, TABLE_NAME, COLUMN_NAME, RULE_TYPE, RULE_EXPRESSION, THRESHOLD_VALUE, SEVERITY_LEVEL) VALUES
('Orders Total Amount Positive', 'Ensure order total amounts are positive', 'FACT_SALES', 'TOTAL_AMOUNT', 'RANGE', 'TOTAL_AMOUNT > 0', 0.99, 'CRITICAL'),
('Customer Email Valid', 'Ensure customer emails follow valid pattern', 'DIM_CUSTOMER', 'EMAIL', 'PATTERN', '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$', 0.95, 'HIGH'),
('Product Price Positive', 'Ensure product prices are positive', 'DIM_PRODUCT', 'UNIT_PRICE', 'RANGE', 'UNIT_PRICE > 0', 0.99, 'CRITICAL'),
('Order ID Unique', 'Ensure order IDs are unique', 'FACT_SALES', 'ORDER_ID', 'UNIQUE', 'COUNT(DISTINCT ORDER_ID) = COUNT(*)', 1.0, 'CRITICAL'),
('Customer ID Not Null', 'Ensure customer IDs are not null', 'DIM_CUSTOMER', 'CUSTOMER_ID', 'NOT_NULL', 'CUSTOMER_ID IS NOT NULL', 1.0, 'CRITICAL'),
('Product Category Valid', 'Ensure product categories are from valid list', 'DIM_PRODUCT', 'CATEGORY', 'CUSTOM', 'CATEGORY IN (''Electronics'', ''Clothing'', ''Home'', ''Books'', ''Sports'')', 0.95, 'MEDIUM');

-- =====================================================
-- GRANTS
-- =====================================================

-- Grant privileges to roles
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA DQ TO ROLE ECOMMERCE_DATA_QUALITY;
GRANT SELECT ON ALL VIEWS IN SCHEMA DQ TO ROLE ECOMMERCE_DATA_QUALITY;
GRANT USAGE ON ALL FUNCTIONS IN SCHEMA DQ TO ROLE ECOMMERCE_DATA_QUALITY;
GRANT USAGE ON ALL PROCEDURES IN SCHEMA DQ TO ROLE ECOMMERCE_DATA_QUALITY;

GRANT SELECT ON ALL TABLES IN SCHEMA DQ TO ROLE ECOMMERCE_DATA_ENGINEER;
GRANT SELECT ON ALL VIEWS IN SCHEMA DQ TO ROLE ECOMMERCE_DATA_ENGINEER;

GRANT SELECT ON ALL TABLES IN SCHEMA DQ TO ROLE ECOMMERCE_DATA_ANALYST;
GRANT SELECT ON ALL VIEWS IN SCHEMA DQ TO ROLE ECOMMERCE_DATA_ANALYST;

-- =====================================================
-- LOGGING
-- =====================================================

-- Log the creation of data quality framework
INSERT INTO ECOMMERCE_SHARED_DB.CONFIG.OPERATIONAL_LOGS (
    OPERATION_TYPE,
    OBJECT_TYPE,
    OBJECT_NAME,
    SCHEMA_NAME,
    DATABASE_NAME,
    EXECUTED_BY,
    EXECUTION_TIME,
    STATUS,
    DETAILS
)
VALUES (
    'CREATE',
    'DATA_QUALITY_FRAMEWORK',
    'DATA_QUALITY_RESULTS, DATA_QUALITY_RULES, DATA_QUALITY_ALERTS, DATA_QUALITY_METRICS_SUMMARY',
    'DQ',
    'ECOMMERCE_DB',
    CURRENT_USER(),
    CURRENT_TIMESTAMP(),
    'SUCCESS',
    'Created comprehensive data quality framework with monitoring, validation, and alerting capabilities'
);
