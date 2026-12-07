# PulseRoute – Marketplace Delivery, Customer Experience & Risk Intelligence Platform

An end-to-end data analytics project that investigates delivery performance, customer experience, seller efficiency and late-delivery risk using the Brazilian E-Commerce Public Dataset by Olist.

## Project Overview

PulseRoute is an analytics platform designed to help an e-commerce marketplace understand delivery delays, identify operational patterns and investigate orders that may be at risk of late delivery.

The project combines Python-based data processing, a MySQL analytical database, advanced SQL analysis, Power BI dashboards, machine learning and a Streamlit application.

## Business Problem

E-commerce marketplaces need to monitor delivery performance and customer satisfaction across sellers, products and geographical regions.

This project investigates:

- What percentage of orders are delivered late?
- Which states and sellers have higher late-delivery rates?
- How does delivery performance relate to customer review scores?
- Which product categories experience more delivery delays?
- How can historical order information help identify potentially late deliveries?

## Technology Stack

| Technology | Purpose |
|---|---|
| Python | Data cleaning, EDA and feature engineering |
| Pandas, NumPy | Data manipulation and analysis |
| Scikit-learn | Late-delivery classification and probability calibration |
| MySQL | Relational data warehouse and SQL analysis |
| Power BI | Interactive business intelligence dashboards |
| Streamlit | Interactive analytics and order investigation |
| Matplotlib | Data visualization |
| Git and GitHub | Version control and project publishing |

## Project Architecture

Raw CSV datasets → Python ETL and cleaning → Processed datasets → MySQL database → SQL analysis and machine learning → Power BI dashboards and Streamlit application.

## Dataset

**Brazilian E-Commerce Public Dataset by Olist**

The dataset contains historical Brazilian e-commerce transactions from 2016–2018.

It includes information about:

- Customers
- Orders
- Order items
- Payments
- Reviews
- Products
- Sellers
- Geolocation
- Product category translations

Dataset source: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

The dataset is provided under the CC BY-NC-SA 4.0 licence. Refer to the original dataset licence and attribution requirements before redistribution or commercial use.

## Data Processing and Analysis

### Python

- Inspected all nine source datasets.
- Analysed missing values, duplicate records and data inconsistencies.
- Converted date columns and investigated missing delivery timestamps.
- Aggregated geolocation records by ZIP prefix.
- Prepared cleaned datasets for database loading.
- Combined order-level customer, payment and review summaries.
- Engineered 22 features for late-delivery modelling.

### MySQL

Created and populated eight relational tables:

- customers
- sellers
- products
- geolocation
- orders
- order_items
- payments
- reviews

Loaded records: **569,703**

SQL analysis included:

- Joins and aggregations
- Common Table Expressions
- Window functions
- ROW_NUMBER, RANK and DENSE_RANK
- LAG and cumulative calculations
- Delivery performance analysis
- Seller and geographical analysis
- Customer segmentation
- Product category performance

## Key Business Findings

| Analysis | Finding |
|---|---:|
| Total orders | 99,441 |
| Delivered orders with usable delivery timestamps | 96,470 |
| Late-delivery rate | 6.77% |
| Late orders | 6,534 |
| Average delivery duration | 12.56 days |
| Average review score | 4.09 / 5 |
| Average review score for on-time deliveries | 4.29 |
| Average review score for late deliveries | 2.27 |

Additional findings:

- Alagoas (AL) had the highest state-level late-delivery rate among the analysed states.
- São Paulo (SP) contributed the largest number of late orders.
- Delivery performance varied across sellers and product categories.
- Late deliveries were associated with lower average review scores. This is an observed association, not proof of causation.

## Power BI Dashboard

The Power BI report contains three analytical pages:

1. **Executive Overview** – Business KPIs, monthly trends, state performance and seller performance.
2. **Customer & Product Insights** – Customer satisfaction, product categories, repeat purchases and customer value segments.
3. **Business Insights & Recommendations** – Key findings and operational recommendations.

## Machine Learning – Late-Delivery Risk

Developed a Logistic Regression classification pipeline to identify potentially late deliveries.

### Methodology

- Target: `is_late`
- Input features: 22
- Chronological 80/20 train-test split
- Class-weighted Logistic Regression
- Sigmoid probability calibration
- Threshold selection using a separate chronological validation period

### Final test-set performance

| Metric | Result |
|---|---:|
| Precision – Late class | 17.22% |
| Recall – Late class | 32.28% |
| F1-score – Late class | 0.22 |
| ROC-AUC | 0.6929 |
| PR-AUC | 0.1589 |
| Brier Score | 0.0619 |
| Selected threshold | 0.12 |

The model flagged 2,502 orders and identified 431 of the 1,335 actual late orders in the chronological test set.

**Model limitation:** Late-delivery detection performance is limited. Its output is an experimental prioritization signal, not a guaranteed prediction or an automatic operational decision.

## Streamlit Application

The Streamlit application provides:

- Executive KPI monitoring
- Delivery performance analysis
- Seller performance analysis
- Customer satisfaction insights
- Product category analysis
- Customer retention and value segmentation
- Order investigation
- Experimental late-delivery risk scoring
- Inspection of all 22 model input features

## Project Structure

```text
PulseRoute/
│
├── data/
│   ├── raw/
│   └── processed/
│
├── notebooks/
│   ├── 01_data_understanding.ipynb
│   ├── 02_data_cleaning.ipynb
│   ├── 03_exploratory_analysis.ipynb
│   └── 04_feature_engineering.ipynb
│
├── sql/
│   ├── database_schema.sql
│   ├── data_validation.sql
│   ├── delivery_analysis.sql
│   ├── seller_analysis.sql
│   ├── customer_analysis.sql
│   └── ...
│
├── ml/
│   ├── late_delivery_model.pkl
│   └── model_features.json
│
├── app/
│   └── streamlit_app.py
│
├── powerbi/
│   └── PulseRoute.pbix
│
├── reports/
│   └── business_recommendations.md
│
├── screenshots/
│
├── requirements.txt
└── README.md
```

## Installation and Execution

### 1. Clone the repository

```bash
git clone https://github.com/YOUR_USERNAME/PulseRoute.git
cd PulseRoute
```

### 2. Install dependencies

```bash
pip install -r requirements.txt
```

### 3. Configure MySQL

- Install MySQL Server.
- Create the `pulseroute_db` database.
- Execute the SQL schema and loading scripts.
- Configure your database credentials through environment variables or a local configuration file.
- Do not commit database passwords.

### 4. Run the Streamlit application

```bash
streamlit run app/streamlit_app.py
```

The application requires the processed datasets, populated MySQL database and saved model artifacts to be available in their expected project locations.

## Future Improvements

- Improve late-delivery model discrimination and recall.
- Investigate additional model algorithms.
- Improve probability calibration and model monitoring.
- Add automated ETL execution.
- Expand operational reporting and interactive filtering.
- Add more robust model validation across different time periods.

## Author

**Ajaybabu Pakala**

B.Tech – Electronics & Communication Engineering

Areas of interest: Data Analytics, Business Intelligence, SQL, Python and Machine Learning.

LinkedIn: https://www.linkedin.com/in/pakala-ajaybabu/

GitHub: https://github.com/ajaypakala/

---

*PulseRoute is an educational and portfolio analytics project based on historical public e-commerce data.*