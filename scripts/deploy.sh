#!/bin/bash

# =====================================================
# E-Commerce Data Platform - Deployment Script
# =====================================================
# This script deploys the complete production e-commerce data platform
# Author: Data Engineering Team
# Date: 2024

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
CONFIG_FILE="$PROJECT_ROOT/config/connection_params.json"
LOG_FILE="$PROJECT_ROOT/logs/deployment.log"

# Create logs directory
mkdir -p "$PROJECT_ROOT/logs"

# Logging function
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}" | tee -a "$LOG_FILE"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ERROR: $1${NC}" | tee -a "$LOG_FILE"
    exit 1
}

warning() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] WARNING: $1${NC}" | tee -a "$LOG_FILE"
}

info() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')] INFO: $1${NC}" | tee -a "$LOG_FILE"
}

# Check prerequisites
check_prerequisites() {
    log "Checking prerequisites..."
    
    # Check if SnowSQL is installed
    if ! command -v snowsql &> /dev/null; then
        error "SnowSQL is not installed. Please install SnowSQL first."
    fi
    
    # Check if Python is installed
    if ! command -v python3 &> /dev/null; then
        error "Python 3 is not installed. Please install Python 3 first."
    fi
    
    # Check if required Python packages are installed
    python3 -c "import snowflake.snowpark" 2>/dev/null || error "Snowpark Python package is not installed. Please install it with: pip install snowflake-snowpark-python"
    
    # Check if config file exists
    if [ ! -f "$CONFIG_FILE" ]; then
        error "Configuration file $CONFIG_FILE not found. Please create it first."
    fi
    
    log "Prerequisites check completed successfully."
}

# Validate configuration
validate_config() {
    log "Validating configuration..."
    
    # Check if config file is valid JSON
    if ! python3 -c "import json; json.load(open('$CONFIG_FILE'))" 2>/dev/null; then
        error "Configuration file is not valid JSON."
    fi
    
    # Extract connection parameters for validation
    ACCOUNT=$(python3 -c "import json; print(json.load(open('$CONFIG_FILE'))['account'])")
    USER=$(python3 -c "import json; print(json.load(open('$CONFIG_FILE'))['user'])")
    DATABASE=$(python3 -c "import json; print(json.load(open('$CONFIG_FILE'))['database'])")
    
    if [ -z "$ACCOUNT" ] || [ -z "$USER" ] || [ -z "$DATABASE" ]; then
        error "Missing required configuration parameters (account, user, database)."
    fi
    
    log "Configuration validation completed successfully."
}

# Deploy environment setup
deploy_environment() {
    log "Deploying environment setup..."
    
    cd "$PROJECT_ROOT"
    
    # Deploy environment setup
    log "Running environment setup..."
    snowsql -f "01_setup/01_environment_setup.sql" || error "Environment setup failed"
    
    # Deploy roles and users
    log "Setting up roles and users..."
    snowsql -f "01_setup/02_roles_and_users.sql" || error "Roles and users setup failed"
    
    # Deploy warehouses
    log "Setting up warehouses..."
    snowsql -f "01_setup/03_warehouses.sql" || error "Warehouse setup failed"
    
    log "Environment setup completed successfully."
}

# Deploy schemas
deploy_schemas() {
    log "Deploying schemas..."
    
    cd "$PROJECT_ROOT"
    
    # Create schemas
    log "Creating schemas..."
    snowsql -f "02_schemas/01_create_schemas.sql" || error "Schema creation failed"
    
    # Grant permissions
    log "Granting permissions..."
    snowsql -f "02_schemas/02_grant_permissions.sql" || error "Permission granting failed"
    
    log "Schema deployment completed successfully."
}

# Deploy data ingestion
deploy_data_ingestion() {
    log "Deploying data ingestion components..."
    
    cd "$PROJECT_ROOT"
    
    # Create external tables
    log "Creating external tables..."
    snowsql -f "03_data_ingestion/01_ext_tables.sql" || error "External tables creation failed"
    
    # Create stages
    log "Creating stages..."
    snowsql -f "03_data_ingestion/02_stages.sql" || error "Stages creation failed"
    
    # Create streams
    log "Creating streams..."
    snowsql -f "03_data_ingestion/03_streams.sql" || error "Streams creation failed"
    
    log "Data ingestion deployment completed successfully."
}

# Deploy data processing
deploy_data_processing() {
    log "Deploying data processing components..."
    
    cd "$PROJECT_ROOT"
    
    # Create staging tables
    log "Creating staging tables..."
    snowsql -f "04_data_processing/01_staging_tables.sql" || error "Staging tables creation failed"
    
    # Create data validation
    log "Creating data validation..."
    snowsql -f "04_data_processing/02_data_validation.sql" || error "Data validation creation failed"
    
    log "Data processing deployment completed successfully."
}

# Deploy data warehouse
deploy_data_warehouse() {
    log "Deploying data warehouse components..."
    
    cd "$PROJECT_ROOT"
    
    # Create dimension tables
    log "Creating dimension tables..."
    snowsql -f "05_data_warehouse/01_dimension_tables.sql" || error "Dimension tables creation failed"
    
    # Create fact tables
    log "Creating fact tables..."
    snowsql -f "05_data_warehouse/02_fact_tables.sql" || error "Fact tables creation failed"
    
    # Create views
    log "Creating views..."
    snowsql -f "05_data_warehouse/03_views.sql" || error "Views creation failed"
    
    # Create dynamic tables
    log "Creating dynamic tables..."
    snowsql -f "05_data_warehouse/04_dynamic_tables.sql" || error "Dynamic tables creation failed"
    
    log "Data warehouse deployment completed successfully."
}

# Deploy orchestration
deploy_orchestration() {
    log "Deploying orchestration components..."
    
    cd "$PROJECT_ROOT"
    
    # Create tasks
    log "Creating orchestration tasks..."
    snowsql -f "06_orchestration/01_tasks.sql" || error "Tasks creation failed"
    
    # Create task dependencies
    log "Setting up task dependencies..."
    snowsql -f "06_orchestration/02_task_dependencies.sql" || error "Task dependencies setup failed"
    
    # Create monitoring
    log "Setting up monitoring..."
    snowsql -f "06_orchestration/03_monitoring.sql" || error "Monitoring setup failed"
    
    log "Orchestration deployment completed successfully."
}

# Deploy data quality
deploy_data_quality() {
    log "Deploying data quality components..."
    
    cd "$PROJECT_ROOT"
    
    # Create quality checks
    log "Creating quality checks..."
    snowsql -f "07_data_quality/01_quality_checks.sql" || error "Quality checks creation failed"
    
    # Create alerting
    log "Creating alerting..."
    snowsql -f "07_data_quality/02_alerting.sql" || error "Alerting creation failed"
    
    # Create anomaly detection
    log "Creating anomaly detection..."
    snowsql -f "07_data_quality/03_anomaly_detection.sql" || error "Anomaly detection creation failed"
    
    log "Data quality deployment completed successfully."
}

# Deploy governance
deploy_governance() {
    log "Deploying governance components..."
    
    cd "$PROJECT_ROOT"
    
    # Create row access policies
    log "Creating row access policies..."
    snowsql -f "08_governance/01_row_access_policies.sql" || error "Row access policies creation failed"
    
    # Create masking policies
    log "Creating masking policies..."
    snowsql -f "08_governance/02_masking_policies.sql" || error "Masking policies creation failed"
    
    # Create audit logging
    log "Creating audit logging..."
    snowsql -f "08_governance/03_audit_logging.sql" || error "Audit logging creation failed"
    
    log "Governance deployment completed successfully."
}

# Deploy optimization
deploy_optimization() {
    log "Deploying optimization components..."
    
    cd "$PROJECT_ROOT"
    
    # Create clustering
    log "Creating clustering..."
    snowsql -f "09_optimization/01_clustering.sql" || error "Clustering creation failed"
    
    # Create materialized views
    log "Creating materialized views..."
    snowsql -f "09_optimization/02_materialized_views.sql" || error "Materialized views creation failed"
    
    # Create query optimization
    log "Creating query optimization..."
    snowsql -f "09_optimization/03_query_optimization.sql" || error "Query optimization creation failed"
    
    log "Optimization deployment completed successfully."
}

# Deploy monitoring
deploy_monitoring() {
    log "Deploying monitoring components..."
    
    cd "$PROJECT_ROOT"
    
    # Create operational metrics
    log "Creating operational metrics..."
    snowsql -f "10_monitoring/01_operational_metrics.sql" || error "Operational metrics creation failed"
    
    # Create cost monitoring
    log "Creating cost monitoring..."
    snowsql -f "10_monitoring/02_cost_monitoring.sql" || error "Cost monitoring creation failed"
    
    # Create performance dashboard
    log "Creating performance dashboard..."
    snowsql -f "10_monitoring/03_performance_dashboard.sql" || error "Performance dashboard creation failed"
    
    log "Monitoring deployment completed successfully."
}

# Test deployment
test_deployment() {
    log "Testing deployment..."
    
    cd "$PROJECT_ROOT"
    
    # Run basic connectivity test
    log "Testing connectivity..."
    python3 -c "
import json
from snowflake.snowpark import Session

with open('$CONFIG_FILE') as f:
    config = json.load(f)

session = Session.builder.configs(config).create()
result = session.sql('SELECT CURRENT_USER(), CURRENT_DATABASE(), CURRENT_SCHEMA()').collect()
print(f'Connected as: {result[0][0]}')
print(f'Database: {result[0][1]}')
print(f'Schema: {result[0][2]}')
session.close()
" || error "Connectivity test failed"
    
    # Test data ingestion
    log "Testing data ingestion..."
    python3 "03_data_ingestion/04_snowpark_ingestion.py" || warning "Data ingestion test failed (this is expected if no data files are present)"
    
    log "Deployment testing completed successfully."
}

# Main deployment function
main() {
    log "Starting E-Commerce Data Platform deployment..."
    
    # Check prerequisites
    check_prerequisites
    
    # Validate configuration
    validate_config
    
    # Deploy components in order
    deploy_environment
    deploy_schemas
    deploy_data_ingestion
    deploy_data_processing
    deploy_data_warehouse
    deploy_orchestration
    deploy_data_quality
    deploy_governance
    deploy_optimization
    deploy_monitoring
    
    # Test deployment
    test_deployment
    
    log "E-Commerce Data Platform deployment completed successfully!"
    log "Next steps:"
    log "1. Resume orchestration tasks: ./scripts/resume_tasks.sh"
    log "2. Load sample data: ./scripts/load_sample_data.sh"
    log "3. Monitor pipeline: ./scripts/monitor.sh"
    log "4. Check logs: tail -f $LOG_FILE"
}

# Handle command line arguments
case "${1:-deploy}" in
    "deploy")
        main
        ;;
    "test")
        test_deployment
        ;;
    "clean")
        log "Cleaning up deployment..."
        # Add cleanup logic here
        ;;
    "help"|"-h"|"--help")
        echo "Usage: $0 [deploy|test|clean|help]"
        echo "  deploy: Full deployment (default)"
        echo "  test:   Test deployment"
        echo "  clean:  Clean up deployment"
        echo "  help:   Show this help"
        ;;
    *)
        error "Unknown command: $1. Use 'help' for usage information."
        ;;
esac
