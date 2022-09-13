-- =====================================================
-- E-Commerce Data Platform - Orchestration Tasks
-- =====================================================
-- This script creates the orchestration tasks for the data pipeline
-- Run this script as DATA_ENGINEER

-- Set context
USE ROLE ECOMMERCE_DATA_ENGINEER;
USE WAREHOUSE ECOMMERCE_WH;
USE DATABASE ECOMMERCE_DB;
USE SCHEMA ORCHESTRATION;

-- =====================================================
-- CREATE PIPELINE TASKS
-- =====================================================

-- Main pipeline start task
CREATE OR REPLACE TASK PIPELINE_START_TASK
    WAREHOUSE = ECOMMERCE_WH
    SCHEDULE = 'USING CRON 0 2 * * * UTC'  -- Daily at 2 AM UTC
AS
    BEGIN
        -- Log pipeline start
        INSERT INTO MGMT.OPERATIONAL_LOGS (
            LOG_ID,
            OPERATION_NAME,
            STATUS,
            MESSAGE,
            EXECUTED_BY,
            EXECUTED_AT,
            ENVIRONMENT
        ) VALUES (
            UUID_STRING(),
            'PIPELINE_START',
            'STARTED',
            'Daily E-Commerce data pipeline started',
            CURRENT_USER(),
            CURRENT_TIMESTAMP(),
            ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
        );
        
        -- Send notification
        CALL SYSTEM$SEND_EMAIL(
            'ECOMMERCE_EMAIL_INT',
            'data-team@ecommerce.com',
            'Daily Pipeline Start',
            'The daily E-Commerce data pipeline has started at ' || CURRENT_TIMESTAMP() || '.'
        );
    END;

-- Data ingestion task
CREATE OR REPLACE TASK DATA_INGESTION_TASK
    WAREHOUSE = ECOMMERCE_WH
    AFTER PIPELINE_START_TASK
AS
    BEGIN
        -- Log ingestion start
        INSERT INTO MGMT.OPERATIONAL_LOGS (
            LOG_ID,
            OPERATION_NAME,
            STATUS,
            MESSAGE,
            EXECUTED_BY,
            EXECUTED_AT,
            ENVIRONMENT
        ) VALUES (
            UUID_STRING(),
            'DATA_INGESTION',
            'STARTED',
            'Data ingestion process started',
            CURRENT_USER(),
            CURRENT_TIMESTAMP(),
            ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
        );
        
        -- Copy data from external tables to staging
        INSERT INTO STG.ORDERS_TBL (
            ORDER_ID, CUSTOMER_ID, ORDER_DATE, PRODUCT_ID, QUANTITY,
            UNIT_PRICE, TOTAL_AMOUNT, SHIPPING_ADDRESS, PAYMENT_METHOD,
            ORDER_STATUS, CREATED_AT, UPDATED_AT, SOURCE_SYSTEM
        )
        SELECT 
            ORDER_ID, CUSTOMER_ID, ORDER_DATE, PRODUCT_ID, QUANTITY,
            UNIT_PRICE, TOTAL_AMOUNT, SHIPPING_ADDRESS, PAYMENT_METHOD,
            ORDER_STATUS, CREATED_AT, UPDATED_AT, 'CSV_EXT'
        FROM EXT.CSV_ORDERS_EXT
        WHERE LOAD_TIMESTAMP > (SELECT COALESCE(MAX(LOAD_TIMESTAMP), '1900-01-01') FROM STG.ORDERS_TBL WHERE SOURCE_SYSTEM = 'CSV_EXT')
        UNION ALL
        SELECT 
            ORDER_ID, CUSTOMER_ID, ORDER_DATE, PRODUCT_ID, QUANTITY,
            UNIT_PRICE, TOTAL_AMOUNT, SHIPPING_ADDRESS:address_line1::STRING, PAYMENT_METHOD,
            ORDER_STATUS, CREATED_AT, UPDATED_AT, 'JSON_EXT'
        FROM EXT.JSON_ORDERS_EXT
        WHERE LOAD_TIMESTAMP > (SELECT COALESCE(MAX(LOAD_TIMESTAMP), '1900-01-01') FROM STG.ORDERS_TBL WHERE SOURCE_SYSTEM = 'JSON_EXT');
        
        -- Log ingestion completion
        INSERT INTO MGMT.OPERATIONAL_LOGS (
            LOG_ID,
            OPERATION_NAME,
            STATUS,
            MESSAGE,
            EXECUTED_BY,
            EXECUTED_AT,
            ENVIRONMENT
        ) VALUES (
            UUID_STRING(),
            'DATA_INGESTION',
            'COMPLETED',
            'Data ingestion process completed successfully',
            CURRENT_USER(),
            CURRENT_TIMESTAMP(),
            ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
        );
    END;

-- Data validation task
CREATE OR REPLACE TASK DATA_VALIDATION_TASK
    WAREHOUSE = ECOMMERCE_WH
    AFTER DATA_INGESTION_TASK
AS
    BEGIN
        -- Log validation start
        INSERT INTO MGMT.OPERATIONAL_LOGS (
            LOG_ID,
            OPERATION_NAME,
            STATUS,
            MESSAGE,
            EXECUTED_BY,
            EXECUTED_AT,
            ENVIRONMENT
        ) VALUES (
            UUID_STRING(),
            'DATA_VALIDATION',
            'STARTED',
            'Data validation process started',
            CURRENT_USER(),
            CURRENT_TIMESTAMP(),
            ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
        );
        
        -- Run data quality checks
        INSERT INTO DQ.DATA_QUALITY_RESULTS (
            CHECK_ID,
            TABLE_NAME,
            CHECK_TYPE,
            CHECK_DESCRIPTION,
            ROWS_CHECKED,
            ROWS_FAILED,
            FAILURE_RATE,
            CHECK_TIMESTAMP
        )
        SELECT 
            UUID_STRING(),
            'STG.ORDERS_TBL',
            'COMPLETENESS',
            'Check for null values in required fields',
            COUNT(*),
            COUNT(CASE WHEN ORDER_ID IS NULL OR CUSTOMER_ID IS NULL OR ORDER_DATE IS NULL THEN 1 END),
            ROUND(COUNT(CASE WHEN ORDER_ID IS NULL OR CUSTOMER_ID IS NULL OR ORDER_DATE IS NULL THEN 1 END) * 100.0 / COUNT(*), 2),
            CURRENT_TIMESTAMP()
        FROM STG.ORDERS_TBL
        WHERE CREATED_AT >= CURRENT_DATE();
        
        -- Log validation completion
        INSERT INTO MGMT.OPERATIONAL_LOGS (
            LOG_ID,
            OPERATION_NAME,
            STATUS,
            MESSAGE,
            EXECUTED_BY,
            EXECUTED_AT,
            ENVIRONMENT
        ) VALUES (
            UUID_STRING(),
            'DATA_VALIDATION',
            'COMPLETED',
            'Data validation process completed',
            CURRENT_USER(),
            CURRENT_TIMESTAMP(),
            ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
        );
    END;

-- Data transformation task
CREATE OR REPLACE TASK DATA_TRANSFORMATION_TASK
    WAREHOUSE = ECOMMERCE_WH
    AFTER DATA_VALIDATION_TASK
AS
    BEGIN
        -- Log transformation start
        INSERT INTO MGMT.OPERATIONAL_LOGS (
            LOG_ID,
            OPERATION_NAME,
            STATUS,
            MESSAGE,
            EXECUTED_BY,
            EXECUTED_AT,
            ENVIRONMENT
        ) VALUES (
            UUID_STRING(),
            'DATA_TRANSFORMATION',
            'STARTED',
            'Data transformation process started',
            CURRENT_USER(),
            CURRENT_TIMESTAMP(),
            ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
        );
        
        -- Transform and load data to data warehouse
        MERGE INTO DWH.FACT_ORDERS AS target
        USING (
            SELECT 
                o.ORDER_ID,
                o.CUSTOMER_ID,
                o.ORDER_DATE,
                o.PRODUCT_ID,
                o.QUANTITY,
                o.UNIT_PRICE,
                o.TOTAL_AMOUNT,
                o.PAYMENT_METHOD,
                o.ORDER_STATUS,
                c.CUSTOMER_SEGMENT,
                p.CATEGORY,
                p.BRAND,
                o.CREATED_AT,
                o.UPDATED_AT
            FROM STG.ORDERS_TBL o
            LEFT JOIN STG.CUSTOMERS_TBL c ON o.CUSTOMER_ID = c.CUSTOMER_ID
            LEFT JOIN STG.PRODUCTS_TBL p ON o.PRODUCT_ID = p.PRODUCT_ID
            WHERE o.CREATED_AT >= CURRENT_DATE()
        ) AS source
        ON target.ORDER_ID = source.ORDER_ID
        WHEN MATCHED THEN
            UPDATE SET
                CUSTOMER_ID = source.CUSTOMER_ID,
                ORDER_DATE = source.ORDER_DATE,
                PRODUCT_ID = source.PRODUCT_ID,
                QUANTITY = source.QUANTITY,
                UNIT_PRICE = source.UNIT_PRICE,
                TOTAL_AMOUNT = source.TOTAL_AMOUNT,
                PAYMENT_METHOD = source.PAYMENT_METHOD,
                ORDER_STATUS = source.ORDER_STATUS,
                CUSTOMER_SEGMENT = source.CUSTOMER_SEGMENT,
                CATEGORY = source.CATEGORY,
                BRAND = source.BRAND,
                UPDATED_AT = source.UPDATED_AT
        WHEN NOT MATCHED THEN
            INSERT (
                ORDER_ID, CUSTOMER_ID, ORDER_DATE, PRODUCT_ID, QUANTITY,
                UNIT_PRICE, TOTAL_AMOUNT, PAYMENT_METHOD, ORDER_STATUS,
                CUSTOMER_SEGMENT, CATEGORY, BRAND, CREATED_AT, UPDATED_AT
            )
            VALUES (
                source.ORDER_ID, source.CUSTOMER_ID, source.ORDER_DATE, source.PRODUCT_ID, source.QUANTITY,
                source.UNIT_PRICE, source.TOTAL_AMOUNT, source.PAYMENT_METHOD, source.ORDER_STATUS,
                source.CUSTOMER_SEGMENT, source.CATEGORY, source.BRAND, source.CREATED_AT, source.UPDATED_AT
            );
        
        -- Log transformation completion
        INSERT INTO MGMT.OPERATIONAL_LOGS (
            LOG_ID,
            OPERATION_NAME,
            STATUS,
            MESSAGE,
            EXECUTED_BY,
            EXECUTED_AT,
            ENVIRONMENT
        ) VALUES (
            UUID_STRING(),
            'DATA_TRANSFORMATION',
            'COMPLETED',
            'Data transformation process completed',
            CURRENT_USER(),
            CURRENT_TIMESTAMP(),
            ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
        );
    END;

-- Data quality monitoring task
CREATE OR REPLACE TASK DATA_QUALITY_MONITORING_TASK
    WAREHOUSE = ECOMMERCE_DQ_WH
    AFTER DATA_TRANSFORMATION_TASK
AS
    BEGIN
        -- Log quality monitoring start
        INSERT INTO MGMT.OPERATIONAL_LOGS (
            LOG_ID,
            OPERATION_NAME,
            STATUS,
            MESSAGE,
            EXECUTED_BY,
            EXECUTED_AT,
            ENVIRONMENT
        ) VALUES (
            UUID_STRING(),
            'DATA_QUALITY_MONITORING',
            'STARTED',
            'Data quality monitoring started',
            CURRENT_USER(),
            CURRENT_TIMESTAMP(),
            ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
        );
        
        -- Run comprehensive quality checks
        INSERT INTO DQ.DATA_QUALITY_RESULTS (
            CHECK_ID,
            TABLE_NAME,
            CHECK_TYPE,
            CHECK_DESCRIPTION,
            ROWS_CHECKED,
            ROWS_FAILED,
            FAILURE_RATE,
            CHECK_TIMESTAMP
        )
        SELECT 
            UUID_STRING(),
            'DWH.FACT_ORDERS',
            'ACCURACY',
            'Check for data consistency between staging and warehouse',
            COUNT(*),
            COUNT(CASE WHEN s.TOTAL_AMOUNT != w.TOTAL_AMOUNT THEN 1 END),
            ROUND(COUNT(CASE WHEN s.TOTAL_AMOUNT != w.TOTAL_AMOUNT THEN 1 END) * 100.0 / COUNT(*), 2),
            CURRENT_TIMESTAMP()
        FROM STG.ORDERS_TBL s
        JOIN DWH.FACT_ORDERS w ON s.ORDER_ID = w.ORDER_ID
        WHERE s.CREATED_AT >= CURRENT_DATE();
        
        -- Log quality monitoring completion
        INSERT INTO MGMT.OPERATIONAL_LOGS (
            LOG_ID,
            OPERATION_NAME,
            STATUS,
            MESSAGE,
            EXECUTED_BY,
            EXECUTED_AT,
            ENVIRONMENT
        ) VALUES (
            UUID_STRING(),
            'DATA_QUALITY_MONITORING',
            'COMPLETED',
            'Data quality monitoring completed',
            CURRENT_USER(),
            CURRENT_TIMESTAMP(),
            ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
        );
    END;

-- Analytics refresh task
CREATE OR REPLACE TASK ANALYTICS_REFRESH_TASK
    WAREHOUSE = ECOMMERCE_ANALYTICS_WH
    AFTER DATA_QUALITY_MONITORING_TASK
AS
    BEGIN
        -- Log analytics refresh start
        INSERT INTO MGMT.OPERATIONAL_LOGS (
            LOG_ID,
            OPERATION_NAME,
            STATUS,
            MESSAGE,
            EXECUTED_BY,
            EXECUTED_AT,
            ENVIRONMENT
        ) VALUES (
            UUID_STRING(),
            'ANALYTICS_REFRESH',
            'STARTED',
            'Analytics refresh started',
            CURRENT_USER(),
            CURRENT_TIMESTAMP(),
            ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
        );
        
        -- Refresh materialized views and summary tables
        ALTER MATERIALIZED VIEW ANALYTICS.DAILY_SALES_SUMMARY REFRESH;
        ALTER MATERIALIZED VIEW ANALYTICS.CUSTOMER_SEGMENT_ANALYSIS REFRESH;
        ALTER MATERIALIZED VIEW ANALYTICS.PRODUCT_PERFORMANCE REFRESH;
        
        -- Update operational metrics
        INSERT INTO MGMT.OPERATIONAL_METRICS (
            METRIC_DATE,
            METRIC_NAME,
            METRIC_VALUE,
            METRIC_UNIT,
            CREATED_AT
        )
        SELECT 
            CURRENT_DATE(),
            'DAILY_ORDERS_COUNT',
            COUNT(*),
            'orders',
            CURRENT_TIMESTAMP()
        FROM DWH.FACT_ORDERS
        WHERE ORDER_DATE = CURRENT_DATE();
        
        -- Log analytics refresh completion
        INSERT INTO MGMT.OPERATIONAL_LOGS (
            LOG_ID,
            OPERATION_NAME,
            STATUS,
            MESSAGE,
            EXECUTED_BY,
            EXECUTED_AT,
            ENVIRONMENT
        ) VALUES (
            UUID_STRING(),
            'ANALYTICS_REFRESH',
            'COMPLETED',
            'Analytics refresh completed',
            CURRENT_USER(),
            CURRENT_TIMESTAMP(),
            ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
        );
    END;

-- Pipeline completion task
CREATE OR REPLACE TASK PIPELINE_COMPLETION_TASK
    WAREHOUSE = ECOMMERCE_WH
    AFTER ANALYTICS_REFRESH_TASK
AS
    BEGIN
        -- Calculate pipeline metrics
        INSERT INTO MGMT.PIPELINE_METRICS (
            PIPELINE_RUN_ID,
            PIPELINE_DATE,
            START_TIME,
            END_TIME,
            DURATION_MINUTES,
            STEPS_COMPLETED,
            TOTAL_STEPS,
            SUCCESS_RATE,
            CREATED_AT
        )
        SELECT 
            UUID_STRING(),
            CURRENT_DATE(),
            MIN(EXECUTED_AT),
            MAX(EXECUTED_AT),
            DATEDIFF('MINUTE', MIN(EXECUTED_AT), MAX(EXECUTED_AT)),
            COUNT(*),
            6,  -- Total expected steps
            ROUND(COUNT(CASE WHEN STATUS = 'COMPLETED' THEN 1 END) * 100.0 / COUNT(*), 2),
            CURRENT_TIMESTAMP()
        FROM MGMT.OPERATIONAL_LOGS
        WHERE OPERATION_NAME IN ('PIPELINE_START', 'DATA_INGESTION', 'DATA_VALIDATION', 'DATA_TRANSFORMATION', 'DATA_QUALITY_MONITORING', 'ANALYTICS_REFRESH')
        AND EXECUTED_AT >= CURRENT_DATE();
        
        -- Log pipeline completion
        INSERT INTO MGMT.OPERATIONAL_LOGS (
            LOG_ID,
            OPERATION_NAME,
            STATUS,
            MESSAGE,
            EXECUTED_BY,
            EXECUTED_AT,
            ENVIRONMENT
        ) VALUES (
            UUID_STRING(),
            'PIPELINE_COMPLETION',
            'COMPLETED',
            'Daily E-Commerce data pipeline completed successfully',
            CURRENT_USER(),
            CURRENT_TIMESTAMP(),
            ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
        );
        
        -- Send completion notification
        CALL SYSTEM$SEND_EMAIL(
            'ECOMMERCE_EMAIL_INT',
            'data-team@ecommerce.com',
            'Daily Pipeline Completion',
            'The daily E-Commerce data pipeline has completed successfully at ' || CURRENT_TIMESTAMP() || '.'
        );
    END;

-- =====================================================
-- CREATE ERROR HANDLING TASKS
-- =====================================================

-- Error handling task
CREATE OR REPLACE TASK PIPELINE_ERROR_HANDLER_TASK
    WAREHOUSE = ECOMMERCE_WH
    SCHEDULE = '1 MINUTE'
AS
    BEGIN
        -- Check for failed tasks in the last hour
        INSERT INTO MGMT.ERROR_LOGS (
            ERROR_ID,
            TASK_NAME,
            ERROR_MESSAGE,
            ERROR_TIMESTAMP,
            RESOLUTION_STATUS,
            CREATED_AT
        )
        SELECT 
            UUID_STRING(),
            TASK_NAME,
            ERROR_MESSAGE,
            SCHEDULED_TIME,
            'PENDING',
            CURRENT_TIMESTAMP()
        FROM TABLE(INFORMATION_SCHEMA.TASK_HISTORY())
        WHERE STATE = 'FAILED'
        AND SCHEDULED_TIME > DATEADD('HOUR', -1, CURRENT_TIMESTAMP())
        AND TASK_NAME LIKE '%PIPELINE%';
        
        -- Send error notification if any failures found
        IF (EXISTS (
            SELECT 1 FROM TABLE(INFORMATION_SCHEMA.TASK_HISTORY())
            WHERE STATE = 'FAILED'
            AND SCHEDULED_TIME > DATEADD('HOUR', -1, CURRENT_TIMESTAMP())
            AND TASK_NAME LIKE '%PIPELINE%'
        )) THEN
            CALL SYSTEM$SEND_EMAIL(
                'ECOMMERCE_EMAIL_INT',
                'data-team@ecommerce.com',
                'Pipeline Error Alert',
                'One or more pipeline tasks have failed. Please check the error logs.'
            );
        END IF;
    END;

-- =====================================================
-- CREATE MAINTENANCE TASKS
-- =====================================================

-- Data cleanup task
CREATE OR REPLACE TASK DATA_CLEANUP_TASK
    WAREHOUSE = ECOMMERCE_WH
    SCHEDULE = 'USING CRON 0 3 * * 0 UTC'  -- Weekly on Sunday at 3 AM UTC
AS
    BEGIN
        -- Clean up old staging data (older than 30 days)
        DELETE FROM STG.ORDERS_TBL 
        WHERE CREATED_AT < DATEADD('DAY', -30, CURRENT_DATE());
        
        DELETE FROM STG.CUSTOMERS_TBL 
        WHERE CREATED_AT < DATEADD('DAY', -30, CURRENT_DATE());
        
        DELETE FROM STG.PRODUCTS_TBL 
        WHERE CREATED_AT < DATEADD('DAY', -30, CURRENT_DATE());
        
        -- Clean up old operational logs (older than 90 days)
        DELETE FROM MGMT.OPERATIONAL_LOGS 
        WHERE EXECUTED_AT < DATEADD('DAY', -90, CURRENT_DATE());
        
        -- Clean up old error logs (older than 30 days)
        DELETE FROM MGMT.ERROR_LOGS 
        WHERE ERROR_TIMESTAMP < DATEADD('DAY', -30, CURRENT_DATE());
        
        -- Log cleanup completion
        INSERT INTO MGMT.OPERATIONAL_LOGS (
            LOG_ID,
            OPERATION_NAME,
            STATUS,
            MESSAGE,
            EXECUTED_BY,
            EXECUTED_AT,
            ENVIRONMENT
        ) VALUES (
            UUID_STRING(),
            'DATA_CLEANUP',
            'COMPLETED',
            'Weekly data cleanup completed',
            CURRENT_USER(),
            CURRENT_TIMESTAMP(),
            ECOMMERCE_SHARED_DB.UTILS.GET_ENVIRONMENT()
        );
    END;

-- =====================================================
-- SUSPEND TASKS (TO BE RESUMED LATER)
-- =====================================================

ALTER TASK PIPELINE_START_TASK SUSPEND;
ALTER TASK DATA_INGESTION_TASK SUSPEND;
ALTER TASK DATA_VALIDATION_TASK SUSPEND;
ALTER TASK DATA_TRANSFORMATION_TASK SUSPEND;
ALTER TASK DATA_QUALITY_MONITORING_TASK SUSPEND;
ALTER TASK ANALYTICS_REFRESH_TASK SUSPEND;
ALTER TASK PIPELINE_COMPLETION_TASK SUSPEND;
ALTER TASK PIPELINE_ERROR_HANDLER_TASK SUSPEND;
ALTER TASK DATA_CLEANUP_TASK SUSPEND;

-- Success message
SELECT 'Orchestration tasks created successfully!' AS STATUS;
