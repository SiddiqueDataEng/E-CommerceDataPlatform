#!/usr/bin/env python3
"""
E-Commerce Data Platform - Snowpark Data Ingestion
==================================================
This script handles data ingestion using Snowpark Python with comprehensive
error handling, monitoring, and logging capabilities.

Author: Data Engineering Team
Date: 2024
"""

import os
import sys
import json
import logging
import pandas as pd
from datetime import datetime, timedelta
from typing import Dict, List, Optional, Tuple
from pathlib import Path

# Snowpark imports
from snowflake.snowpark import Session, DataFrame
from snowflake.snowpark.types import StructType, StructField, StringType, IntegerType, DecimalType, DateType, TimestampType
from snowflake.snowpark.exceptions import SnowparkSQLException

# Configuration
CONFIG_FILE = "config/connection_params.json"
LOG_FILE = "logs/ingestion.log"

class DataIngestionEngine:
    """
    Main data ingestion engine using Snowpark Python
    """
    
    def __init__(self, config_file: str = CONFIG_FILE):
        """
        Initialize the data ingestion engine
        
        Args:
            config_file: Path to configuration file
        """
        self.config_file = config_file
        self.session = None
        self.logger = self._setup_logging()
        self.ingestion_stats = {
            'files_processed': 0,
            'rows_ingested': 0,
            'errors': 0,
            'start_time': None,
            'end_time': None
        }
        
    def _setup_logging(self) -> logging.Logger:
        """
        Setup logging configuration
        
        Returns:
            Configured logger
        """
        # Create logs directory if it doesn't exist
        os.makedirs('logs', exist_ok=True)
        
        # Configure logging
        logging.basicConfig(
            level=logging.INFO,
            format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
            handlers=[
                logging.FileHandler(LOG_FILE),
                logging.StreamHandler(sys.stdout)
            ]
        )
        
        return logging.getLogger(__name__)
    
    def _load_config(self) -> Dict:
        """
        Load configuration from JSON file
        
        Returns:
            Configuration dictionary
        """
        try:
            with open(self.config_file, 'r') as f:
                config = json.load(f)
            self.logger.info(f"Configuration loaded from {self.config_file}")
            return config
        except FileNotFoundError:
            self.logger.error(f"Configuration file {self.config_file} not found")
            raise
        except json.JSONDecodeError as e:
            self.logger.error(f"Invalid JSON in configuration file: {e}")
            raise
    
    def _create_snowpark_session(self, config: Dict) -> Session:
        """
        Create Snowpark session
        
        Args:
            config: Configuration dictionary
            
        Returns:
            Snowpark session
        """
        try:
            session = Session.builder.configs(config).create()
            self.logger.info("Snowpark session created successfully")
            return session
        except Exception as e:
            self.logger.error(f"Failed to create Snowpark session: {e}")
            raise
    
    def _get_file_schema(self, file_type: str, table_name: str) -> StructType:
        """
        Get schema for different file types
        
        Args:
            file_type: Type of file (csv, json)
            table_name: Name of the table
            
        Returns:
            Snowpark schema
        """
        schemas = {
            'csv_orders': StructType([
                StructField("ORDER_ID", StringType(), True),
                StructField("CUSTOMER_ID", StringType(), True),
                StructField("ORDER_DATE", DateType(), True),
                StructField("PRODUCT_ID", StringType(), True),
                StructField("QUANTITY", IntegerType(), True),
                StructField("UNIT_PRICE", DecimalType(10, 2), True),
                StructField("TOTAL_AMOUNT", DecimalType(10, 2), True),
                StructField("SHIPPING_ADDRESS", StringType(), True),
                StructField("PAYMENT_METHOD", StringType(), True),
                StructField("ORDER_STATUS", StringType(), True),
                StructField("CREATED_AT", TimestampType(), True),
                StructField("UPDATED_AT", TimestampType(), True)
            ]),
            'csv_customers': StructType([
                StructField("CUSTOMER_ID", StringType(), True),
                StructField("FIRST_NAME", StringType(), True),
                StructField("LAST_NAME", StringType(), True),
                StructField("EMAIL", StringType(), True),
                StructField("PHONE", StringType(), True),
                StructField("DATE_OF_BIRTH", DateType(), True),
                StructField("GENDER", StringType(), True),
                StructField("ADDRESS_LINE1", StringType(), True),
                StructField("ADDRESS_LINE2", StringType(), True),
                StructField("CITY", StringType(), True),
                StructField("STATE", StringType(), True),
                StructField("POSTAL_CODE", StringType(), True),
                StructField("COUNTRY", StringType(), True),
                StructField("CUSTOMER_SINCE", DateType(), True),
                StructField("LOYALTY_POINTS", IntegerType(), True),
                StructField("CUSTOMER_STATUS", StringType(), True),
                StructField("CREATED_AT", TimestampType(), True),
                StructField("UPDATED_AT", TimestampType(), True)
            ]),
            'csv_products': StructType([
                StructField("PRODUCT_ID", StringType(), True),
                StructField("PRODUCT_NAME", StringType(), True),
                StructField("PRODUCT_DESCRIPTION", StringType(), True),
                StructField("CATEGORY", StringType(), True),
                StructField("SUB_CATEGORY", StringType(), True),
                StructField("BRAND", StringType(), True),
                StructField("UNIT_PRICE", DecimalType(10, 2), True),
                StructField("COST_PRICE", DecimalType(10, 2), True),
                StructField("WEIGHT", DecimalType(8, 3), True),
                StructField("DIMENSIONS", StringType(), True),
                StructField("SUPPLIER_ID", StringType(), True),
                StructField("SUPPLIER_NAME", StringType(), True),
                StructField("PRODUCT_STATUS", StringType(), True),
                StructField("CREATED_AT", TimestampType(), True),
                StructField("UPDATED_AT", TimestampType(), True)
            ])
        }
        
        schema_key = f"{file_type}_{table_name}"
        if schema_key in schemas:
            return schemas[schema_key]
        else:
            raise ValueError(f"Schema not found for {schema_key}")
    
    def _validate_data(self, df: DataFrame, table_name: str) -> Tuple[bool, List[str]]:
        """
        Validate data quality
        
        Args:
            df: Snowpark DataFrame
            table_name: Name of the table
            
        Returns:
            Tuple of (is_valid, error_messages)
        """
        errors = []
        
        try:
            # Check for null values in required fields
            if table_name == 'orders':
                null_check = df.filter(
                    (df.ORDER_ID.isNull()) | 
                    (df.CUSTOMER_ID.isNull()) | 
                    (df.ORDER_DATE.isNull())
                ).count()
                if null_check > 0:
                    errors.append(f"Found {null_check} rows with null required fields")
                
                # Check for invalid amounts
                invalid_amounts = df.filter(df.TOTAL_AMOUNT <= 0).count()
                if invalid_amounts > 0:
                    errors.append(f"Found {invalid_amounts} rows with invalid amounts")
                    
            elif table_name == 'customers':
                null_check = df.filter(
                    (df.CUSTOMER_ID.isNull()) | 
                    (df.EMAIL.isNull())
                ).count()
                if null_check > 0:
                    errors.append(f"Found {null_check} rows with null required fields")
                
                # Check for invalid emails
                invalid_emails = df.filter(~df.EMAIL.like('%@%')).count()
                if invalid_emails > 0:
                    errors.append(f"Found {invalid_emails} rows with invalid email format")
                    
            elif table_name == 'products':
                null_check = df.filter(
                    (df.PRODUCT_ID.isNull()) | 
                    (df.PRODUCT_NAME.isNull()) | 
                    (df.UNIT_PRICE.isNull())
                ).count()
                if null_check > 0:
                    errors.append(f"Found {null_check} rows with null required fields")
                
                # Check for invalid prices
                invalid_prices = df.filter(df.UNIT_PRICE <= 0).count()
                if invalid_prices > 0:
                    errors.append(f"Found {invalid_prices} rows with invalid prices")
            
            return len(errors) == 0, errors
            
        except Exception as e:
            errors.append(f"Data validation error: {str(e)}")
            return False, errors
    
    def _ingest_csv_file(self, file_path: str, stage_name: str, table_name: str) -> bool:
        """
        Ingest CSV file into Snowflake
        
        Args:
            file_path: Path to CSV file
            stage_name: Name of the stage
            table_name: Name of the target table
            
        Returns:
            True if successful, False otherwise
        """
        try:
            self.logger.info(f"Starting ingestion of {file_path} to {table_name}")
            
            # Upload file to stage
            upload_result = self.session.file.put(file_path, f"@{stage_name}")
            self.logger.info(f"File uploaded: {upload_result}")
            
            # Get schema
            schema = self._get_file_schema('csv', table_name)
            
            # Read data from stage
            df = self.session.read.schema(schema).csv(f"@{stage_name}")
            
            # Validate data
            is_valid, errors = self._validate_data(df, table_name)
            if not is_valid:
                for error in errors:
                    self.logger.error(f"Data validation error: {error}")
                return False
            
            # Copy data to staging table
            target_table = f"STG.{table_name.upper()}_TBL"
            result = df.copy_into_table(target_table, format_type_options={"skip_header": 1})
            
            self.logger.info(f"Successfully ingested {result.rows_inserted} rows to {target_table}")
            self.ingestion_stats['rows_ingested'] += result.rows_inserted
            self.ingestion_stats['files_processed'] += 1
            
            return True
            
        except Exception as e:
            self.logger.error(f"Error ingesting {file_path}: {str(e)}")
            self.ingestion_stats['errors'] += 1
            return False
    
    def _ingest_json_file(self, file_path: str, stage_name: str, table_name: str) -> bool:
        """
        Ingest JSON file into Snowflake
        
        Args:
            file_path: Path to JSON file
            stage_name: Name of the stage
            table_name: Name of the target table
            
        Returns:
            True if successful, False otherwise
        """
        try:
            self.logger.info(f"Starting JSON ingestion of {file_path} to {table_name}")
            
            # Upload file to stage
            upload_result = self.session.file.put(file_path, f"@{stage_name}")
            self.logger.info(f"File uploaded: {upload_result}")
            
            # Read JSON data
            df = self.session.read.json(f"@{stage_name}")
            
            # Copy data to staging table
            target_table = f"STG.{table_name.upper()}_TBL"
            result = df.copy_into_table(target_table)
            
            self.logger.info(f"Successfully ingested {result.rows_inserted} rows to {target_table}")
            self.ingestion_stats['rows_ingested'] += result.rows_inserted
            self.ingestion_stats['files_processed'] += 1
            
            return True
            
        except Exception as e:
            self.logger.error(f"Error ingesting {file_path}: {str(e)}")
            self.ingestion_stats['errors'] += 1
            return False
    
    def _log_ingestion_metrics(self):
        """
        Log ingestion metrics to Snowflake
        """
        try:
            metrics_data = {
                'INGESTION_DATE': datetime.now().date(),
                'FILES_PROCESSED': self.ingestion_stats['files_processed'],
                'ROWS_INGESTED': self.ingestion_stats['rows_ingested'],
                'ERRORS': self.ingestion_stats['errors'],
                'START_TIME': self.ingestion_stats['start_time'],
                'END_TIME': self.ingestion_stats['end_time'],
                'DURATION_MINUTES': (self.ingestion_stats['end_time'] - self.ingestion_stats['start_time']).total_seconds() / 60 if self.ingestion_stats['start_time'] and self.ingestion_stats['end_time'] else 0
            }
            
            # Create DataFrame and insert into metrics table
            metrics_df = self.session.create_dataframe([metrics_data])
            metrics_df.write.mode("append").save_as_table("MGMT.INGESTION_METRICS")
            
            self.logger.info("Ingestion metrics logged successfully")
            
        except Exception as e:
            self.logger.error(f"Error logging metrics: {str(e)}")
    
    def run_ingestion(self, data_directory: str = "data") -> bool:
        """
        Run the complete data ingestion process
        
        Args:
            data_directory: Directory containing data files
            
        Returns:
            True if successful, False otherwise
        """
        self.ingestion_stats['start_time'] = datetime.now()
        self.logger.info("Starting data ingestion process")
        
        try:
            # Load configuration and create session
            config = self._load_config()
            self.session = self._create_snowpark_session(config)
            
            # Define ingestion mappings
            ingestion_mappings = [
                # CSV files
                {'pattern': '*.csv', 'stage': 'CSV_ORDERS_STAGE', 'table': 'orders', 'method': 'csv'},
                {'pattern': 'customers_*.csv', 'stage': 'CSV_CUSTOMERS_STAGE', 'table': 'customers', 'method': 'csv'},
                {'pattern': 'products_*.csv', 'stage': 'CSV_PRODUCTS_STAGE', 'table': 'products', 'method': 'csv'},
                # JSON files
                {'pattern': '*.json', 'stage': 'JSON_ORDERS_STAGE', 'table': 'orders', 'method': 'json'},
                {'pattern': 'inventory_*.json', 'stage': 'JSON_INVENTORY_STAGE', 'table': 'inventory', 'method': 'json'}
            ]
            
            # Process files
            data_path = Path(data_directory)
            if not data_path.exists():
                self.logger.error(f"Data directory {data_directory} does not exist")
                return False
            
            for mapping in ingestion_mappings:
                pattern = mapping['pattern']
                stage_name = mapping['stage']
                table_name = mapping['table']
                method = mapping['method']
                
                # Find matching files
                files = list(data_path.glob(pattern))
                self.logger.info(f"Found {len(files)} files matching pattern {pattern}")
                
                for file_path in files:
                    try:
                        if method == 'csv':
                            success = self._ingest_csv_file(str(file_path), stage_name, table_name)
                        elif method == 'json':
                            success = self._ingest_json_file(str(file_path), stage_name, table_name)
                        
                        if success:
                            self.logger.info(f"Successfully processed {file_path}")
                        else:
                            self.logger.error(f"Failed to process {file_path}")
                            
                    except Exception as e:
                        self.logger.error(f"Error processing {file_path}: {str(e)}")
                        self.ingestion_stats['errors'] += 1
            
            # Log final metrics
            self.ingestion_stats['end_time'] = datetime.now()
            self._log_ingestion_metrics()
            
            # Log summary
            duration = self.ingestion_stats['end_time'] - self.ingestion_stats['start_time']
            self.logger.info(f"Ingestion completed in {duration}")
            self.logger.info(f"Files processed: {self.ingestion_stats['files_processed']}")
            self.logger.info(f"Rows ingested: {self.ingestion_stats['rows_ingested']}")
            self.logger.info(f"Errors: {self.ingestion_stats['errors']}")
            
            return self.ingestion_stats['errors'] == 0
            
        except Exception as e:
            self.logger.error(f"Fatal error during ingestion: {str(e)}")
            return False
            
        finally:
            if self.session:
                self.session.close()
                self.logger.info("Snowpark session closed")


def main():
    """
    Main function to run the data ingestion
    """
    try:
        # Create ingestion engine
        engine = DataIngestionEngine()
        
        # Run ingestion
        success = engine.run_ingestion()
        
        if success:
            print("Data ingestion completed successfully!")
            sys.exit(0)
        else:
            print("Data ingestion completed with errors!")
            sys.exit(1)
            
    except Exception as e:
        print(f"Fatal error: {str(e)}")
        sys.exit(1)


if __name__ == "__main__":
    main()
