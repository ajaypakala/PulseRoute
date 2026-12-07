# PulseRoute – Marketplace Delivery, Customer Experience & Risk Intelligence Platform

An end-to-end data analytics project that investigates delivery performance, customer experience, seller efficiency, and late-delivery risk using the Brazilian E-Commerce Public Dataset by Olist.

**Built with:** Python · Pandas · MySQL · SQL · Scikit-learn · Power BI · Streamlit

---

## Project Overview

PulseRoute is an analytics platform designed to help an e-commerce marketplace understand delivery delays, identify operational patterns, evaluate customer experience, and investigate orders that may be at risk of late delivery.

The project combines Python-based data processing, a MySQL analytical database, advanced SQL analysis, Power BI dashboards, machine learning, and an interactive Streamlit application.

## Business Problem

E-commerce marketplaces need to monitor delivery performance and customer satisfaction across sellers, products, and geographical regions.

PulseRoute investigates:

- What percentage of orders are delivered late?
- Which states and sellers have higher late-delivery rates?
- How does delivery performance relate to customer review scores?
- Which product categories experience more delivery delays?
- How can historical order information help identify potentially late deliveries?

## Technology Stack

| Technology | Purpose |
|---|---|
| Python | Data cleaning, EDA, feature engineering |
| Pandas, NumPy | Data manipulation and analysis |
| MySQL | Relational database and SQL analysis |
| Scikit-learn | Late-delivery classification and probability calibration |
| Power BI | Business intelligence dashboards |
| Streamlit | Interactive analytics and order investigation |
| Matplotlib, Plotly | Data visualization |
| Git and GitHub | Version control and project publishing |

## Project Architecture

```text
Olist Raw CSV Datasets
        |
        v
Python Data Processing
(Cleaning, Validation, EDA)
        |
        v
Processed Datasets
        |
        v
MySQL Database
(8 Relational Tables)
        |
        v
SQL Business Analysis
        |
        +----------------------+
        |                      |
        v                      v
Machine Learning          Power BI
Late-Delivery Risk        Dashboards
        |                      |
        v                      |
Streamlit Analytics Application
        |
        v
Order Investigation and Risk Scoring
```

## Dataset

**Brazilian E-Commerce Public Dataset by Olist**

Source: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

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

The dataset is provided under the **CC BY-NC-SA 4.0** licence. Refer to the original dataset licence and attribution requirements before redistribution or commercial use.

**Dataset availability:** Raw and processed CSV files are excluded from this GitHub repository. Download the original dataset from Kaggle and prepare the project data directories before running the application.

## Data Processing and Analysis

### Python

- Inspected all nine source datasets.
- Analysed missing values, duplicate records, and data inconsistencies.
- Converted date columns and investigated missing delivery timestamps.
- Aggregated geolocation records by ZIP prefix.
- Prepared cleaned datasets for database loading.
- Combined order-level customer, payment, and review summaries.
- Engineered 22 features for late-delivery modelling.

### MySQL

Created and populated eight relational tables:

1. customers
2. sellers
3. products
4. geolocation
5. orders
6. order_items
7. payments
8. reviews

**Total records loaded: 569,703**

SQL analysis included:

- Joins and aggregations
- Common Table Expressions (CTEs)
- Window functions
- ROW_NUMBER, RANK, and DENSE_RANK
- LAG and cumulative calculations
- Delivery performance analysis
- Seller and geographical analysis
- Customer segmentation
- Product category performance

The repository includes the analytical SQL queries in `sql/Queries.sql`.

## Key Business Findings

| Analysis | Finding |
|---|---:|
| Total orders | 99,441 |
| Delivered orders with usable delivery timestamps | 96,470 |
| Late orders | 6,534 |
| Late-delivery rate | 6.77% |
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

The Power BI report contains three analytical pages.

### 1. Executive Overview

- Total orders and revenue
- Average order value
- Late-delivery rate and late orders
- Average review score
- Monthly delivery trends
- State and seller performance

![Executive Overview](screenshots/powerbi_executive_overview.png)

### 2. Customer & Product Insights

- Customer satisfaction by delivery status
- Product category delivery performance
- Repeat-purchase segmentation
- Customer value segmentation

![Customer and Product Insights](screenshots/powerbi_customer_insights.png)

### 3. Business Insights & Recommendations

- Delivery performance findings
- Customer satisfaction insights
- Geographic and seller performance
- Customer retention and value insights
- Operational recommendations

![Business Insights and Recommendations](screenshots/powerbi_business_recommendations.png)

## Machine Learning – Late-Delivery Risk

Developed a Logistic Regression classification pipeline to identify potentially late deliveries.

### Methodology

- Target variable: `is_late`
- Input features: 22
- Chronological 80/20 train-test split
- Class-weighted Logistic Regression
- Sigmoid probability calibration
- Threshold selection using a separate chronological validation period

### Final Test-Set Performance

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

The Streamlit application brings the analytics and model outputs together in an interactive interface.

Features include:

1. Executive Overview
2. Delivery Performance
3. Seller Performance
4. Customer Satisfaction
5. Product Category Performance
6. Customer Retention
7. Customer Value Segmentation
8. Order Investigation
9. Experimental Late-Delivery Risk Model

The Order Investigation section allows users to look up an order, inspect its details, and review its experimental risk score and historical delivery outcome.

The application also provides inspection of all 22 model input features.

### Application Screenshots

**Executive Overview**

![Streamlit Executive Overview](screenshots/streamlit_executive_overview.png)

**Delivery Performance**

![Streamlit Delivery Performance](screenshots/streamlit_delivery_performance.png)

**Order Investigation**

![Streamlit Order Investigation](screenshots/streamlit_order_investigation.png)

## Project Structure

This is the structure of the files currently included in the GitHub repository:

```text
PulseRoute/
│
├── app/
│   └── streamlit_app.py
│
├── ml/
│   ├── 04_feature_engineering.ipynb
│   ├── late_delivery_model.pkl
│   └── model_features.json
│
├── notebooks/
│   └── 01_data_understanding.ipynb
│
├── powerbi/
│   └── PulseRoute.pbix
│
├── screenshots/
│   ├── powerbi_business_recommendations.png
│   ├── powerbi_customer_insights.png
│   ├── powerbi_executive_overview.png
│   ├── streamlit_delivery_performance.png
│   ├── streamlit_executive_overview.png
│   └── streamlit_order_investigation.png
│
├── sql/
│   └── Queries.sql
│
├── src/
│   └── load_data.py
│
├── .gitignore
├── README.md
└── requirements.txt
```

The `data/raw/` and `data/processed/` directories are intentionally excluded from GitHub because they contain dataset files.

## Installation and Execution

### 1. Clone the repository

```bash
git clone https://github.com/ajaypakala/PulseRoute.git
cd PulseRoute
```

### 2. Create a Python environment

Python 3.11 is used for the Streamlit application.

```bash
py -3.11 -m venv .venv
```

Activate it on Windows:

```powershell
.venv\Scripts\activate
```

### 3. Install dependencies

```bash
python -m pip install -r requirements.txt
```

### 4. Download and prepare the dataset

- Download the Brazilian E-Commerce Public Dataset by Olist from Kaggle.
- Create the `data/raw/` and `data/processed/` directories.
- Place the original CSV files in `data/raw/`.
- Prepare the cleaned CSV files in `data/processed/` using the project data-processing workflow.

### 5. Configure MySQL

- Install and start MySQL Server.
- Create a database named `pulseroute_db`.
- Create and populate the eight relational tables described in the MySQL section.
- Use `sql/Queries.sql` for the included analytical queries.
- Configure your local database connection settings for the Streamlit application.
- Keep database credentials private. Do not commit passwords or secret configuration files.

**Note:** The current repository contains the analytical SQL query file, not a standalone database schema and full data-loading script bundle. The populated database and processed datasets must be prepared separately.

### 6. Run the Streamlit application

```bash
python -m streamlit run app/streamlit_app.py
```

The application requires the processed datasets, populated MySQL database, and saved model artifacts to be available in their expected project locations.

## Future Improvements

- Improve late-delivery model discrimination and recall.
- Investigate additional classification algorithms.
- Improve probability calibration and model monitoring.
- Add automated ETL execution.
- Expand operational reporting and interactive filtering.
- Add more robust model validation across different time periods.

## Author

**Ajaybabu Pakala**

B.Tech – Electronics & Communication Engineering

Areas of interest: Data Analytics, Business Intelligence, SQL, Python, and Machine Learning.

- **LinkedIn:** https://www.linkedin.com/in/ajaybabu-pakala/
- **GitHub:** https://github.com/ajaypakala/

---

*PulseRoute is an educational and portfolio analytics project based on historical public e-commerce data.*
