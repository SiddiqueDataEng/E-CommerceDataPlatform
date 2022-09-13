-- =====================================================
-- E-Commerce Data Platform - Roles and Users Setup
-- =====================================================
-- This script creates a comprehensive role-based access control system
-- Run this script as SECURITYADMIN

-- Set context
USE ROLE SECURITYADMIN;

-- =====================================================
-- CREATE ROLES
-- =====================================================

-- System Administrator Role (highest privileges)
CREATE ROLE IF NOT EXISTS ECOMMERCE_SYSADMIN
    COMMENT = 'System administrator for E-Commerce platform with full access';

-- Data Engineering Role (pipeline management)
CREATE ROLE IF NOT EXISTS ECOMMERCE_DATA_ENGINEER
    COMMENT = 'Data engineers who manage and maintain data pipelines';

-- Data Analyst Role (read access to processed data)
CREATE ROLE IF NOT EXISTS ECOMMERCE_DATA_ANALYST
    COMMENT = 'Data analysts who analyze business data and create reports';

-- Business User Role (limited access with masking)
CREATE ROLE IF NOT EXISTS ECOMMERCE_BUSINESS_USER
    COMMENT = 'Business users with masked access to sensitive data';

-- Data Quality Role (quality monitoring and testing)
CREATE ROLE IF NOT EXISTS ECOMMERCE_DATA_QUALITY
    COMMENT = 'Data quality engineers who monitor and test data integrity';

-- Operations Role (monitoring and alerting)
CREATE ROLE IF NOT EXISTS ECOMMERCE_OPERATIONS
    COMMENT = 'Operations team who monitor system health and performance';

-- Auditor Role (read-only access to audit logs)
CREATE ROLE IF NOT EXISTS ECOMMERCE_AUDITOR
    COMMENT = 'Auditors with read-only access to audit logs and compliance data';

-- Developer Role (development environment access)
CREATE ROLE IF NOT EXISTS ECOMMERCE_DEVELOPER
    COMMENT = 'Developers with access to development and testing environments';

-- =====================================================
-- CREATE USERS
-- =====================================================

-- Create system administrator user
CREATE USER IF NOT EXISTS ECOMMERCE_ADMIN
    PASSWORD = 'ChangeMe123!'
    LOGIN_NAME = 'ECOMMERCE_ADMIN'
    DISPLAY_NAME = 'E-Commerce System Administrator'
    EMAIL = 'admin@ecommerce.com'
    DEFAULT_ROLE = ECOMMERCE_SYSADMIN
    DEFAULT_WAREHOUSE = ECOMMERCE_WH
    DEFAULT_DATABASE = ECOMMERCE_DB
    DEFAULT_SCHEMA = ECOMMERCE_DB.MGMT
    COMMENT = 'System administrator for E-Commerce platform';

-- Create data engineer user
CREATE USER IF NOT EXISTS DATA_ENGINEER_01
    PASSWORD = 'ChangeMe123!'
    LOGIN_NAME = 'DATA_ENGINEER_01'
    DISPLAY_NAME = 'Data Engineer 01'
    EMAIL = 'data.engineer@ecommerce.com'
    DEFAULT_ROLE = ECOMMERCE_DATA_ENGINEER
    DEFAULT_WAREHOUSE = ECOMMERCE_WH
    DEFAULT_DATABASE = ECOMMERCE_DB
    DEFAULT_SCHEMA = ECOMMERCE_DB.STG
    COMMENT = 'Primary data engineer for E-Commerce platform';

-- Create data analyst user
CREATE USER IF NOT EXISTS DATA_ANALYST_01
    PASSWORD = 'ChangeMe123!'
    LOGIN_NAME = 'DATA_ANALYST_01'
    DISPLAY_NAME = 'Data Analyst 01'
    EMAIL = 'data.analyst@ecommerce.com'
    DEFAULT_ROLE = ECOMMERCE_DATA_ANALYST
    DEFAULT_WAREHOUSE = ECOMMERCE_ANALYTICS_WH
    DEFAULT_DATABASE = ECOMMERCE_DB
    DEFAULT_SCHEMA = ECOMMERCE_DB.MGMT
    COMMENT = 'Primary data analyst for E-Commerce platform';

-- Create business user
CREATE USER IF NOT EXISTS BUSINESS_USER_01
    PASSWORD = 'ChangeMe123!'
    LOGIN_NAME = 'BUSINESS_USER_01'
    DISPLAY_NAME = 'Business User 01'
    EMAIL = 'business.user@ecommerce.com'
    DEFAULT_ROLE = ECOMMERCE_BUSINESS_USER
    DEFAULT_WAREHOUSE = ECOMMERCE_ANALYTICS_WH
    DEFAULT_DATABASE = ECOMMERCE_DB
    DEFAULT_SCHEMA = ECOMMERCE_DB.MGMT
    COMMENT = 'Business user for E-Commerce platform';

-- Create data quality engineer
CREATE USER IF NOT EXISTS DATA_QUALITY_01
    PASSWORD = 'ChangeMe123!'
    LOGIN_NAME = 'DATA_QUALITY_01'
    DISPLAY_NAME = 'Data Quality Engineer 01'
    EMAIL = 'data.quality@ecommerce.com'
    DEFAULT_ROLE = ECOMMERCE_DATA_QUALITY
    DEFAULT_WAREHOUSE = ECOMMERCE_WH
    DEFAULT_DATABASE = ECOMMERCE_DB
    DEFAULT_SCHEMA = ECOMMERCE_DB.DQ
    COMMENT = 'Data quality engineer for E-Commerce platform';

-- Create operations engineer
CREATE USER IF NOT EXISTS OPERATIONS_01
    PASSWORD = 'ChangeMe123!'
    LOGIN_NAME = 'OPERATIONS_01'
    DISPLAY_NAME = 'Operations Engineer 01'
    EMAIL = 'operations@ecommerce.com'
    DEFAULT_ROLE = ECOMMERCE_OPERATIONS
    DEFAULT_WAREHOUSE = ECOMMERCE_WH
    DEFAULT_DATABASE = ECOMMERCE_DB
    DEFAULT_SCHEMA = ECOMMERCE_DB.MGMT
    COMMENT = 'Operations engineer for E-Commerce platform';

-- Create auditor
CREATE USER IF NOT EXISTS AUDITOR_01
    PASSWORD = 'ChangeMe123!'
    LOGIN_NAME = 'AUDITOR_01'
    DISPLAY_NAME = 'Auditor 01'
    EMAIL = 'auditor@ecommerce.com'
    DEFAULT_ROLE = ECOMMERCE_AUDITOR
    DEFAULT_WAREHOUSE = ECOMMERCE_ANALYTICS_WH
    DEFAULT_DATABASE = ECOMMERCE_DB
    DEFAULT_SCHEMA = ECOMMERCE_DB.MGMT
    COMMENT = 'Auditor for E-Commerce platform';

-- Create developer
CREATE USER IF NOT EXISTS DEVELOPER_01
    PASSWORD = 'ChangeMe123!'
    LOGIN_NAME = 'DEVELOPER_01'
    DISPLAY_NAME = 'Developer 01'
    EMAIL = 'developer@ecommerce.com'
    DEFAULT_ROLE = ECOMMERCE_DEVELOPER
    DEFAULT_WAREHOUSE = ECOMMERCE_DEV_WH
    DEFAULT_DATABASE = ECOMMERCE_DEV_DB
    DEFAULT_SCHEMA = ECOMMERCE_DEV_DB.STG
    COMMENT = 'Developer for E-Commerce platform';

-- =====================================================
-- GRANT ROLE HIERARCHY
-- =====================================================

-- Grant roles to users
GRANT ROLE ECOMMERCE_SYSADMIN TO USER ECOMMERCE_ADMIN;
GRANT ROLE ECOMMERCE_DATA_ENGINEER TO USER DATA_ENGINEER_01;
GRANT ROLE ECOMMERCE_DATA_ANALYST TO USER DATA_ANALYST_01;
GRANT ROLE ECOMMERCE_BUSINESS_USER TO USER BUSINESS_USER_01;
GRANT ROLE ECOMMERCE_DATA_QUALITY TO USER DATA_QUALITY_01;
GRANT ROLE ECOMMERCE_OPERATIONS TO USER OPERATIONS_01;
GRANT ROLE ECOMMERCE_AUDITOR TO USER AUDITOR_01;
GRANT ROLE ECOMMERCE_DEVELOPER TO USER DEVELOPER_01;

-- Grant role hierarchy (least privilege principle)
GRANT ROLE ECOMMERCE_DATA_ENGINEER TO ROLE ECOMMERCE_SYSADMIN;
GRANT ROLE ECOMMERCE_DATA_ANALYST TO ROLE ECOMMERCE_SYSADMIN;
GRANT ROLE ECOMMERCE_BUSINESS_USER TO ROLE ECOMMERCE_SYSADMIN;
GRANT ROLE ECOMMERCE_DATA_QUALITY TO ROLE ECOMMERCE_SYSADMIN;
GRANT ROLE ECOMMERCE_OPERATIONS TO ROLE ECOMMERCE_SYSADMIN;
GRANT ROLE ECOMMERCE_AUDITOR TO ROLE ECOMMERCE_SYSADMIN;
GRANT ROLE ECOMMERCE_DEVELOPER TO ROLE ECOMMERCE_SYSADMIN;

-- Grant data quality role to data engineer (for quality checks)
GRANT ROLE ECOMMERCE_DATA_QUALITY TO ROLE ECOMMERCE_DATA_ENGINEER;

-- Grant operations role to data engineer (for monitoring)
GRANT ROLE ECOMMERCE_OPERATIONS TO ROLE ECOMMERCE_DATA_ENGINEER;

-- =====================================================
-- GRANT DATABASE PRIVILEGES
-- =====================================================

-- Grant privileges on production database
GRANT USAGE ON DATABASE ECOMMERCE_DB TO ROLE ECOMMERCE_SYSADMIN;
GRANT USAGE ON DATABASE ECOMMERCE_DB TO ROLE ECOMMERCE_DATA_ENGINEER;
GRANT USAGE ON DATABASE ECOMMERCE_DB TO ROLE ECOMMERCE_DATA_ANALYST;
GRANT USAGE ON DATABASE ECOMMERCE_DB TO ROLE ECOMMERCE_BUSINESS_USER;
GRANT USAGE ON DATABASE ECOMMERCE_DB TO ROLE ECOMMERCE_DATA_QUALITY;
GRANT USAGE ON DATABASE ECOMMERCE_DB TO ROLE ECOMMERCE_OPERATIONS;
GRANT USAGE ON DATABASE ECOMMERCE_DB TO ROLE ECOMMERCE_AUDITOR;

-- Grant privileges on development database
GRANT USAGE ON DATABASE ECOMMERCE_DEV_DB TO ROLE ECOMMERCE_SYSADMIN;
GRANT USAGE ON DATABASE ECOMMERCE_DEV_DB TO ROLE ECOMMERCE_DEVELOPER;

-- Grant privileges on testing database
GRANT USAGE ON DATABASE ECOMMERCE_TEST_DB TO ROLE ECOMMERCE_SYSADMIN;
GRANT USAGE ON DATABASE ECOMMERCE_TEST_DB TO ROLE ECOMMERCE_DEVELOPER;

-- Grant privileges on shared database
GRANT USAGE ON DATABASE ECOMMERCE_SHARED_DB TO ROLE ECOMMERCE_SYSADMIN;
GRANT USAGE ON DATABASE ECOMMERCE_SHARED_DB TO ROLE ECOMMERCE_DATA_ENGINEER;
GRANT USAGE ON DATABASE ECOMMERCE_SHARED_DB TO ROLE ECOMMERCE_DATA_QUALITY;

-- =====================================================
-- GRANT WAREHOUSE PRIVILEGES
-- =====================================================

-- Grant warehouse usage to appropriate roles
GRANT USAGE ON WAREHOUSE ECOMMERCE_WH TO ROLE ECOMMERCE_SYSADMIN;
GRANT USAGE ON WAREHOUSE ECOMMERCE_WH TO ROLE ECOMMERCE_DATA_ENGINEER;
GRANT USAGE ON WAREHOUSE ECOMMERCE_WH TO ROLE ECOMMERCE_DATA_QUALITY;
GRANT USAGE ON WAREHOUSE ECOMMERCE_WH TO ROLE ECOMMERCE_OPERATIONS;

GRANT USAGE ON WAREHOUSE ECOMMERCE_ANALYTICS_WH TO ROLE ECOMMERCE_SYSADMIN;
GRANT USAGE ON WAREHOUSE ECOMMERCE_ANALYTICS_WH TO ROLE ECOMMERCE_DATA_ANALYST;
GRANT USAGE ON WAREHOUSE ECOMMERCE_ANALYTICS_WH TO ROLE ECOMMERCE_BUSINESS_USER;
GRANT USAGE ON WAREHOUSE ECOMMERCE_ANALYTICS_WH TO ROLE ECOMMERCE_AUDITOR;

GRANT USAGE ON WAREHOUSE ECOMMERCE_DEV_WH TO ROLE ECOMMERCE_SYSADMIN;
GRANT USAGE ON WAREHOUSE ECOMMERCE_DEV_WH TO ROLE ECOMMERCE_DEVELOPER;

-- =====================================================
-- GRANT INTEGRATION PRIVILEGES
-- =====================================================

-- Grant notification integration privileges
GRANT USAGE ON INTEGRATION ECOMMERCE_EMAIL_INT TO ROLE ECOMMERCE_SYSADMIN;
GRANT USAGE ON INTEGRATION ECOMMERCE_EMAIL_INT TO ROLE ECOMMERCE_DATA_ENGINEER;
GRANT USAGE ON INTEGRATION ECOMMERCE_EMAIL_INT TO ROLE ECOMMERCE_OPERATIONS;

-- Grant API integration privileges
GRANT USAGE ON INTEGRATION ECOMMERCE_API_INT TO ROLE ECOMMERCE_SYSADMIN;
GRANT USAGE ON INTEGRATION ECOMMERCE_API_INT TO ROLE ECOMMERCE_DATA_ENGINEER;

-- =====================================================
-- GRANT RESOURCE MONITOR PRIVILEGES
-- =====================================================

GRANT MONITOR ON RESOURCE MONITOR ECOMMERCE_MONITOR TO ROLE ECOMMERCE_SYSADMIN;
GRANT MONITOR ON RESOURCE MONITOR ECOMMERCE_MONITOR TO ROLE ECOMMERCE_OPERATIONS;

-- =====================================================
-- CREATE ROLE DESCRIPTIONS FOR DOCUMENTATION
-- =====================================================

-- Create a table to document role purposes and responsibilities
USE DATABASE ECOMMERCE_SHARED_DB;
USE SCHEMA CONFIG;

CREATE OR REPLACE TABLE ROLE_DOCUMENTATION (
    ROLE_NAME STRING PRIMARY KEY,
    ROLE_DESCRIPTION STRING,
    RESPONSIBILITIES ARRAY,
    RESTRICTIONS ARRAY,
    CREATED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP(),
    UPDATED_AT TIMESTAMP_NTZ DEFAULT CURRENT_TIMESTAMP()
);

-- Insert role documentation
INSERT INTO ROLE_DOCUMENTATION (ROLE_NAME, ROLE_DESCRIPTION, RESPONSIBILITIES, RESTRICTIONS) VALUES
('ECOMMERCE_SYSADMIN', 'System administrator with full access to all resources', 
 ARRAY_CONSTRUCT('Manage all databases, warehouses, and users', 'Grant and revoke privileges', 'Monitor system health', 'Configure security policies'),
 ARRAY_CONSTRUCT('Must follow change management procedures', 'All changes must be logged', 'Cannot bypass audit logging')),

('ECOMMERCE_DATA_ENGINEER', 'Data engineers who build and maintain data pipelines',
 ARRAY_CONSTRUCT('Create and modify data pipelines', 'Monitor data quality', 'Optimize query performance', 'Manage data transformations'),
 ARRAY_CONSTRUCT('Cannot access sensitive customer data directly', 'Must follow data quality standards', 'All pipeline changes must be tested')),

('ECOMMERCE_DATA_ANALYST', 'Data analysts who analyze business data and create reports',
 ARRAY_CONSTRUCT('Query business data for analysis', 'Create reports and dashboards', 'Perform ad-hoc analysis', 'Share insights with business teams'),
 ARRAY_CONSTRUCT('Cannot modify data structures', 'Cannot access raw data sources', 'Must use approved data models')),

('ECOMMERCE_BUSINESS_USER', 'Business users with limited access to masked data',
 ARRAY_CONSTRUCT('View business reports', 'Access operational dashboards', 'Generate standard reports', 'Monitor business metrics'),
 ARRAY_CONSTRUCT('Cannot access raw data', 'Cannot see sensitive information', 'Limited to approved data views')),

('ECOMMERCE_DATA_QUALITY', 'Data quality engineers who monitor and test data integrity',
 ARRAY_CONSTRUCT('Monitor data quality metrics', 'Investigate data quality issues', 'Create quality test cases', 'Alert on quality problems'),
 ARRAY_CONSTRUCT('Cannot modify production data', 'Must follow quality testing procedures', 'All quality issues must be documented')),

('ECOMMERCE_OPERATIONS', 'Operations team who monitor system health and performance',
 ARRAY_CONSTRUCT('Monitor system performance', 'Respond to alerts', 'Manage operational tasks', 'Track system metrics'),
 ARRAY_CONSTRUCT('Cannot modify data structures', 'Cannot access business data directly', 'Must follow incident procedures')),

('ECOMMERCE_AUDITOR', 'Auditors with read-only access to audit logs and compliance data',
 ARRAY_CONSTRUCT('Review audit logs', 'Generate compliance reports', 'Monitor access patterns', 'Validate security controls'),
 ARRAY_CONSTRUCT('Read-only access only', 'Cannot modify any data', 'Must maintain audit independence')),

('ECOMMERCE_DEVELOPER', 'Developers with access to development and testing environments',
 ARRAY_CONSTRUCT('Develop and test new features', 'Create proof of concepts', 'Debug data issues', 'Optimize queries'),
 ARRAY_CONSTRUCT('Cannot access production data', 'Must use development environments', 'All changes must be reviewed'));

-- Success message
SELECT 'Roles and users setup completed successfully!' AS STATUS;
