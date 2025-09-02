# Olist E-commerce SQL Analysis Project

**Author**: Jiage Hu  
**Project Title**: E-commerce Data Analysis with Olist Dataset  
**Tools Used**: MySQL, Python (ETL), Power BI  

## Project Overview

This project utilizes the public Olist dataset from Kaggle to simulate a real-world e-commerce business intelligence environment. It includes the full pipeline from raw data ingestion, data modeling, SQL-based analysis, to dashboard visualization.

The goal is to demonstrate strong data analysis capabilities using SQL and Power BI, which are essential skills for roles like Data Analyst and Financial Analyst.

## Directory Structure

```
olist-sql-project/
├── ddl/              # DDL scripts to create staging, dimension, and fact tables
├── etl/              # Python scripts to ingest CSVs into MySQL staging tables
├── sql/analysis/     # 30+ SQL scripts for business KPIs and exploratory metrics
├── bi/               # Power BI report files (.pbix)
├── data/             # Raw and intermediate CSV files
└── README.md         # Project introduction and explanation
```

## Database Design

- **Staging Tables (`stg_`)**: Directly ingest raw CSV data into MySQL.
- **Dimension Tables (`dim_`)**: Cleaned reference data for customers, sellers, products, and calendar dates.
- **Fact Tables (`fct_`)**: Transactional data such as orders, payments, reviews.

Data modeling follows a **star schema**, enabling efficient analytical querying in Power BI.

## Key Analysis Themes

### 1. Core Business Metrics
- Gross Merchandise Volume (GMV)
- Number of Orders
- Average Order Value (AOV)
- Order status distribution

### 2. Customer Behavior & Retention
- Cohort analysis based on `customer_unique_id`
- Repeat purchase rate
- Average customer lifespan and frequency

### 3. Product & Seller Analysis
- Top categories by GMV and sales volume
- Seller performance metrics (order count, GMV, review score)
- Freight value contribution per order

### 4. Financial Indicators
- Payment method structure
- Installment patterns and average payment value

### 5. Logistics & Fulfillment
- Delivery time vs estimated delivery
- Shipment delay rate
- Analysis of weekend orders and carrier timelines

## Power BI Dashboard

The dashboard consists of 4 major pages:

1. **KPI Overview**: Core metrics with filters by year, category, and state.
2. **Customer Behavior**: Retention cohort, repurchase funnel, user geographic map.
3. **Product & Seller Insights**: Dynamic slicers and ranking visuals.
4. **Logistics Performance**: Delivery efficiency and review vs delivery correlation.

Power BI is connected directly to the MySQL database using the native connector. Star schema relationships are built between `dim_` and `fct_` tables.

## Reflections

This project showcases the entire analytics workflow:
- Data modeling with strong attention to normalization and business keys
- Extensive SQL transformations and analysis using window functions, CTEs, joins
- Effective BI storytelling with professional dashboards

The end-to-end setup simulates a real data analyst project from raw data to executive insights.