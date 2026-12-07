CREATE DATABASE pulseroute_db;
USE pulseroute_db;

CREATE TABLE customers (
    customer_id VARCHAR(50) PRIMARY KEY,
    customer_unique_id VARCHAR(50),
    customer_zip_code_prefix VARCHAR(10),
    customer_city VARCHAR(100),
    customer_state VARCHAR(20)
);

SHOW TABLES;

DESCRIBE customers;

CREATE TABLE sellers (
    seller_id VARCHAR(50) PRIMARY KEY,
    seller_zip_code_prefix VARCHAR(10),
    seller_city VARCHAR(100),
    seller_state VARCHAR(20)
);

DESCRIBE sellers;

DROP TABLE sellers;

CREATE TABLE products (
    product_id VARCHAR(50) PRIMARY KEY,
    product_category_name VARCHAR(100),
    product_name_lenght INT,
    product_description_lenght INT,
    product_photos_qty INT,
    product_weight_g DECIMAL(10,2),
    product_length_cm DECIMAL(10,2),
    product_height_cm DECIMAL(10,2),
    product_width_cm DECIMAL(10,2),
    product_category_english VARCHAR(100)
);

DESCRIBE products;

CREATE TABLE geolocation (
    geolocation_zip_code_prefix VARCHAR(10) PRIMARY KEY,
    geolocation_lat DECIMAL(10,7),
    geolocation_lng DECIMAL(10,7),
    geolocation_city VARCHAR(100),
    geolocation_state VARCHAR(20),
    record_count INT
);

DESCRIBE geolocation;

CREATE TABLE orders (
    order_id VARCHAR(50) PRIMARY KEY,
    customer_id VARCHAR(50) NOT NULL,
    order_status VARCHAR(20),

    order_purchase_timestamp DATETIME(6),
    order_approved_at DATETIME(6),
    order_delivered_carrier_date DATETIME(6),
    order_delivered_customer_date DATETIME(6),
    order_estimated_delivery_date DATETIME(6),

    customer_state CHAR(2),
    customer_city VARCHAR(100),
    customer_zip_code_prefix VARCHAR(10),

    total_payment DECIMAL(12,2),
    payment_records INT,
    payment_methods INT,
    total_installments INT,
    zero_payment_records INT,

    review_count INT,
    average_review_score DECIMAL(4,2),
    minimum_review_score INT,
    maximum_review_score INT,

    CONSTRAINT fk_orders_customer
        FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id)
);

DESCRIBE orders;

CREATE TABLE order_items (
    order_id VARCHAR(50) NOT NULL,
    order_item_id INT NOT NULL,
    product_id VARCHAR(50) NOT NULL,
    seller_id VARCHAR(50) NOT NULL,
    shipping_limit_date DATETIME(6),
    price DECIMAL(12,2),
    freight_value DECIMAL(12,2),

    PRIMARY KEY (order_id, order_item_id),

    CONSTRAINT fk_items_order
        FOREIGN KEY (order_id)
        REFERENCES orders(order_id),

    CONSTRAINT fk_items_product
        FOREIGN KEY (product_id)
        REFERENCES products(product_id),

    CONSTRAINT fk_items_seller
        FOREIGN KEY (seller_id)
        REFERENCES sellers(seller_id)
);

DESCRIBE order_items;

CREATE TABLE payments (
    order_id VARCHAR(50) NOT NULL,
    payment_sequential INT NOT NULL,
    payment_type VARCHAR(30),
    payment_installments INT,
    payment_value DECIMAL(12,2),

    PRIMARY KEY (order_id, payment_sequential),

    CONSTRAINT fk_payments_order
        FOREIGN KEY (order_id)
        REFERENCES orders(order_id)
);

DESCRIBE payments;

CREATE TABLE reviews (
    review_id VARCHAR(50) NOT NULL,
    order_id VARCHAR(50) NOT NULL,
    review_score INT,
    review_comment_title TEXT,
    review_comment_message TEXT,
    review_creation_date DATETIME(6),
    review_answer_timestamp DATETIME(6),

    PRIMARY KEY (review_id, order_id),

    CONSTRAINT fk_reviews_order
        FOREIGN KEY (order_id)
        REFERENCES orders(order_id)
);

DESCRIBE reviews;

USE pulseroute_db;

SELECT COUNT(*) AS total_customers
FROM customers;

SELECT * FROM customers LIMIT 5;

SELECT COUNT(*)
FROM sellers;

USE pulseroute_db;

SELECT 'customers' AS table_name, COUNT(*) AS total_records FROM customers
UNION ALL
SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL
SELECT 'products', COUNT(*) FROM products
UNION ALL
SELECT 'geolocation', COUNT(*) FROM geolocation
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL
SELECT 'payments', COUNT(*) FROM payments
UNION ALL
SELECT 'reviews', COUNT(*) FROM reviews;

USE pulseroute_db;

SELECT
    'Orders missing customer_id' AS check_name,
    COUNT(*) AS issue_count
FROM orders
WHERE customer_id IS NULL

UNION ALL

SELECT
    'Orders missing purchase timestamp',
    COUNT(*)
FROM orders
WHERE order_purchase_timestamp IS NULL

UNION ALL

SELECT
    'Orders with delivery before purchase',
    COUNT(*)
FROM orders
WHERE order_delivered_customer_date < order_purchase_timestamp

UNION ALL

SELECT
    'Invalid review scores',
    COUNT(*)
FROM reviews
WHERE review_score NOT BETWEEN 1 AND 5

UNION ALL

SELECT
    'Order items without matching orders',
    COUNT(*)
FROM order_items oi
LEFT JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

SELECT
    'Payments without matching orders',
    COUNT(*)
FROM payments p
LEFT JOIN orders o
    ON p.order_id = o.order_id
WHERE o.order_id IS NULL

UNION ALL

SELECT
    'Reviews without matching orders',
    COUNT(*)
FROM reviews r
LEFT JOIN orders o
    ON r.order_id = o.order_id
WHERE o.order_id IS NULL;

WITH delivery_status AS (
    SELECT
        order_id,
        DATEDIFF(
            DATE(order_delivered_customer_date),
            DATE(order_estimated_delivery_date)
        ) AS delay_days
    FROM orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
)

SELECT
    CASE
        WHEN delay_days > 0 THEN 'Late'
        ELSE 'On Time'
    END AS delivery_status,

    COUNT(*) AS total_orders,

    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage

FROM delivery_status
GROUP BY
    CASE
        WHEN delay_days > 0 THEN 'Late'
        ELSE 'On Time'
    END;
    

USE pulseroute_db;

SELECT
    COUNT(*) AS total_late_orders,

    ROUND(AVG(delay_days), 2) AS average_delay_days,

    MAX(delay_days) AS maximum_delay_days,

    MIN(delay_days) AS minimum_delay_days

FROM (
    SELECT
        DATEDIFF(
            DATE(order_delivered_customer_date),
            DATE(order_estimated_delivery_date)
        ) AS delay_days

    FROM orders

    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
) AS delivery_data

WHERE delay_days > 0;


USE pulseroute_db;

WITH delivered_orders AS (
    SELECT
        order_id,
        CASE
            WHEN DATEDIFF(
                DATE(order_delivered_customer_date),
                DATE(order_estimated_delivery_date)
            ) > 0 THEN 1
            ELSE 0
        END AS is_late,

        DATEDIFF(
            DATE(order_delivered_customer_date),
            DATE(order_estimated_delivery_date)
        ) AS delay_days

    FROM orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
),

seller_order_performance AS (
    SELECT DISTINCT
        oi.seller_id,
        oi.order_id,
        d.is_late,
        d.delay_days

    FROM order_items oi
    INNER JOIN delivered_orders d
        ON oi.order_id = d.order_id
),

seller_summary AS (
    SELECT
        seller_id,
        COUNT(*) AS total_orders,

        SUM(is_late) AS late_orders,

        ROUND(
            SUM(is_late) * 100.0 / COUNT(*),
            2
        ) AS late_delivery_rate,

        ROUND(
            AVG(
                CASE
                    WHEN is_late = 1 THEN delay_days
                END
            ),
            2
        ) AS average_delay_days

    FROM seller_order_performance
    GROUP BY seller_id
)

SELECT
    seller_id,
    total_orders,
    late_orders,
    late_delivery_rate,
    average_delay_days

FROM seller_summary

WHERE total_orders >= 50

ORDER BY late_delivery_rate DESC
LIMIT 10;

WITH delivery_data AS (
    SELECT
        customer_state,

        DATEDIFF(
            DATE(order_delivered_customer_date),
            DATE(order_estimated_delivery_date)
        ) AS delay_days

    FROM orders

    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
),

state_summary AS (
    SELECT
        customer_state,

        COUNT(*) AS total_orders,

        SUM(
            CASE WHEN delay_days > 0 THEN 1 ELSE 0 END
        ) AS late_orders,

        SUM(
            CASE WHEN delay_days <= 0 THEN 1 ELSE 0 END
        ) AS on_time_orders,

        ROUND(
            SUM(CASE WHEN delay_days > 0 THEN 1 ELSE 0 END)
            * 100.0 / COUNT(*),
            2
        ) AS late_delivery_rate,

        ROUND(AVG(delay_days), 2) AS average_delay_days

    FROM delivery_data
    GROUP BY customer_state
)

SELECT *
FROM state_summary
WHERE total_orders >= 100
ORDER BY late_delivery_rate DESC;

WITH delivery_reviews AS (
    SELECT
        CASE
            WHEN DATEDIFF(
                DATE(order_delivered_customer_date),
                DATE(order_estimated_delivery_date)
            ) > 0 THEN 'Late'
            ELSE 'On Time'
        END AS delivery_status,

        average_review_score

    FROM orders

    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
      AND average_review_score IS NOT NULL
)

SELECT
    delivery_status,
    COUNT(*) AS reviewed_orders,
    ROUND(AVG(average_review_score), 2) AS average_review_score,
    MIN(average_review_score) AS minimum_review_score,
    MAX(average_review_score) AS maximum_review_score

FROM delivery_reviews

GROUP BY delivery_status

ORDER BY average_review_score;

WITH monthly_delivery AS (
    SELECT
        DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS order_month,

        DATEDIFF(
            DATE(order_delivered_customer_date),
            DATE(order_estimated_delivery_date)
        ) AS delay_days

    FROM orders

    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
)

SELECT
    order_month,
    COUNT(*) AS total_orders,

    SUM(CASE
        WHEN delay_days > 0 THEN 1
        ELSE 0
    END) AS late_orders,

    ROUND(
        SUM(CASE
            WHEN delay_days > 0 THEN 1
            ELSE 0
        END) * 100.0 / COUNT(*),
        2
    ) AS late_delivery_rate,

    ROUND(AVG(delay_days), 2) AS average_days_vs_estimate

FROM monthly_delivery

GROUP BY order_month
ORDER BY order_month;

WITH delivered_orders AS (
    SELECT
        order_id,
        customer_state,
        DATEDIFF(
            DATE(order_delivered_customer_date),
            DATE(order_estimated_delivery_date)
        ) AS delay_days
    FROM orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
),

seller_routes AS (
    SELECT DISTINCT
        oi.order_id,
        oi.seller_id,
        d.customer_state,
        s.seller_state,
        d.delay_days
    FROM order_items oi
    JOIN delivered_orders d
        ON oi.order_id = d.order_id
    JOIN sellers s
        ON oi.seller_id = s.seller_id
),

route_summary AS (
    SELECT
        seller_state,
        customer_state,
        COUNT(*) AS total_orders,

        SUM(CASE
            WHEN delay_days > 0 THEN 1
            ELSE 0
        END) AS late_orders,

        ROUND(
            SUM(CASE
                WHEN delay_days > 0 THEN 1
                ELSE 0
            END) * 100.0 / COUNT(*),
            2
        ) AS late_delivery_rate,

        ROUND(AVG(delay_days), 2) AS average_days_vs_estimate

    FROM seller_routes
    GROUP BY seller_state, customer_state
)

SELECT *
FROM route_summary
WHERE total_orders >= 100
ORDER BY late_delivery_rate DESC
LIMIT 15;

WITH delivered_orders AS (
    SELECT
        order_id,
        DATEDIFF(
            DATE(order_delivered_customer_date),
            DATE(order_estimated_delivery_date)
        ) AS delay_days
    FROM orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
),

category_orders AS (
    SELECT DISTINCT
        oi.order_id,
        p.product_category_english,
        d.delay_days
    FROM order_items oi
    JOIN delivered_orders d
        ON oi.order_id = d.order_id
    JOIN products p
        ON oi.product_id = p.product_id
)

SELECT
    COALESCE(product_category_english, 'Unknown') AS product_category,
    COUNT(*) AS total_orders,

    SUM(CASE
        WHEN delay_days > 0 THEN 1
        ELSE 0
    END) AS late_orders,

    ROUND(
        SUM(CASE
            WHEN delay_days > 0 THEN 1
            ELSE 0
        END) * 100.0 / COUNT(*),
        2
    ) AS late_delivery_rate,

    ROUND(AVG(delay_days), 2) AS average_days_vs_estimate

FROM category_orders
GROUP BY product_category_english
HAVING COUNT(*) >= 100
ORDER BY late_delivery_rate DESC
LIMIT 15;

SELECT
    payment_type,
    COUNT(*) AS payment_records,
    COUNT(DISTINCT order_id) AS unique_orders,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(AVG(payment_value), 2) AS average_payment_value,
    ROUND(AVG(payment_installments), 2) AS average_installments

FROM payments

GROUP BY payment_type
ORDER BY total_payment_value DESC;

WITH order_payment AS (
    SELECT
        order_id,
        SUM(payment_value) AS order_value
    FROM payments
    GROUP BY order_id
),

payment_method AS (
    SELECT
        order_id,
        GROUP_CONCAT(
            DISTINCT payment_type
            ORDER BY payment_type
            SEPARATOR ', '
        ) AS payment_methods
    FROM payments
    GROUP BY order_id
),

combined AS (
    SELECT
        pm.payment_methods,
        op.order_id,
        op.order_value
    FROM order_payment op
    JOIN payment_method pm
        ON op.order_id = pm.order_id
)

SELECT
    payment_methods,
    COUNT(*) AS total_orders,
    ROUND(AVG(order_value), 2) AS average_order_value,
    ROUND(MIN(order_value), 2) AS minimum_order_value,
    ROUND(MAX(order_value), 2) AS maximum_order_value,
    ROUND(SUM(order_value), 2) AS total_payment_value

FROM combined
GROUP BY payment_methods
ORDER BY total_payment_value DESC;

WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS total_orders,
        SUM(o.total_payment) AS total_spent
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
),

customer_segments AS (
    SELECT
        customer_unique_id,
        total_orders,
        total_spent,
        CASE
            WHEN total_orders = 1 THEN 'One-time customer'
            WHEN total_orders = 2 THEN 'Two orders'
            ELSE 'Repeat customer (3+ orders)'
        END AS customer_segment
    FROM customer_orders
)

SELECT
    customer_segment,
    COUNT(*) AS total_customers,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),
        2
    ) AS customer_percentage,
    ROUND(AVG(total_orders), 2) AS average_orders,
    ROUND(AVG(total_spent), 2) AS average_customer_spend

FROM customer_segments
GROUP BY customer_segment
ORDER BY average_orders;

WITH customer_spending AS (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS total_orders,
        SUM(o.total_payment) AS total_spent
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
),

spending_segments AS (
    SELECT
        customer_unique_id,
        total_orders,
        total_spent,
        CASE
            WHEN total_spent < 100 THEN 'Low Value'
            WHEN total_spent < 500 THEN 'Medium Value'
            WHEN total_spent < 1000 THEN 'High Value'
            ELSE 'Very High Value'
        END AS customer_segment
    FROM customer_spending
)

SELECT
    customer_segment,
    COUNT(*) AS total_customers,
    ROUND(AVG(total_spent), 2) AS average_spend,
    ROUND(SUM(total_spent), 2) AS total_revenue,
    ROUND(
        SUM(total_spent) * 100.0 /
        SUM(SUM(total_spent)) OVER (),
        2
    ) AS revenue_percentage
FROM spending_segments
GROUP BY customer_segment
ORDER BY
    CASE customer_segment
        WHEN 'Low Value' THEN 1
        WHEN 'Medium Value' THEN 2
        WHEN 'High Value' THEN 3
        WHEN 'Very High Value' THEN 4
    END;
    
WITH customer_activity AS (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS total_orders,
        MAX(o.order_purchase_timestamp) AS last_purchase_date,
        SUM(o.total_payment) AS total_spent
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
),

dataset_reference AS (
    SELECT MAX(order_purchase_timestamp) AS reference_date
    FROM orders
),

customer_recency AS (
    SELECT
        ca.*,
        DATEDIFF(
            dr.reference_date,
            ca.last_purchase_date
        ) AS days_since_last_purchase
    FROM customer_activity ca
    CROSS JOIN dataset_reference dr
)

SELECT
    CASE
        WHEN days_since_last_purchase <= 90
            THEN 'Recent (0-90 days)'
        WHEN days_since_last_purchase <= 180
            THEN 'At Risk (91-180 days)'
        ELSE 'Inactive (180+ days)'
    END AS customer_status,

    COUNT(*) AS total_customers,
    ROUND(AVG(total_orders), 2) AS average_orders,
    ROUND(AVG(total_spent), 2) AS average_spend,
    ROUND(AVG(days_since_last_purchase), 2)
        AS average_days_since_purchase

FROM customer_recency
GROUP BY customer_status
ORDER BY average_days_since_purchase;

WITH customer_first_purchase AS (
    SELECT
        c.customer_unique_id,
        MIN(o.order_purchase_timestamp) AS first_purchase_date
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
),

customer_cohorts AS (
    SELECT
        customer_unique_id,
        DATE_FORMAT(first_purchase_date, '%Y-%m') AS cohort_month
    FROM customer_first_purchase
),

customer_activity AS (
    SELECT DISTINCT
        c.customer_unique_id,
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS activity_month
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
),

cohort_activity AS (
    SELECT
        cc.cohort_month,
        ca.activity_month,
        TIMESTAMPDIFF(
            MONTH,
            STR_TO_DATE(
                CONCAT(cc.cohort_month, '-01'),
                '%Y-%m-%d'
            ),
            STR_TO_DATE(
                CONCAT(ca.activity_month, '-01'),
                '%Y-%m-%d'
            )
        ) AS month_number,
        COUNT(DISTINCT cc.customer_unique_id) AS active_customers
    FROM customer_cohorts cc
    JOIN customer_activity ca
        ON cc.customer_unique_id = ca.customer_unique_id
    GROUP BY
        cc.cohort_month,
        ca.activity_month
)

SELECT
    cohort_month,
    month_number,
    active_customers,
    FIRST_VALUE(active_customers) OVER (
        PARTITION BY cohort_month
        ORDER BY month_number
    ) AS cohort_size,
    ROUND(
        active_customers * 100.0 /
        FIRST_VALUE(active_customers) OVER (
            PARTITION BY cohort_month
            ORDER BY month_number
        ),
        2
    ) AS retention_percentage
FROM cohort_activity
ORDER BY cohort_month, month_number;

WITH RECURSIVE

customer_first_purchase AS (
    SELECT
        c.customer_unique_id,
        MIN(o.order_purchase_timestamp) AS first_purchase_date
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
),

customer_cohorts AS (
    SELECT
        customer_unique_id,
        CAST(
            DATE_FORMAT(first_purchase_date, '%Y-%m-01')
            AS DATE
        ) AS cohort_month
    FROM customer_first_purchase
),

customer_activity AS (
    SELECT DISTINCT
        c.customer_unique_id,
        CAST(
            DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m-01')
            AS DATE
        ) AS activity_month
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
),

cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(*) AS cohort_size
    FROM customer_cohorts
    GROUP BY cohort_month
),

reference_month AS (
    SELECT
        CAST(
            DATE_FORMAT(
                MAX(order_purchase_timestamp),
                '%Y-%m-01'
            ) AS DATE
        ) AS max_month
    FROM orders
),

month_numbers AS (
    SELECT 0 AS month_number

    UNION ALL

    SELECT month_number + 1
    FROM month_numbers
    WHERE month_number < 30
),

cohort_grid AS (
    SELECT
        cs.cohort_month,
        cs.cohort_size,
        mn.month_number,
        DATE_ADD(
            cs.cohort_month,
            INTERVAL mn.month_number MONTH
        ) AS activity_month
    FROM cohort_sizes cs
    CROSS JOIN month_numbers mn
    CROSS JOIN reference_month rm
    WHERE DATE_ADD(
        cs.cohort_month,
        INTERVAL mn.month_number MONTH
    ) <= rm.max_month
),

monthly_activity AS (
    SELECT
        cc.cohort_month,
        ca.activity_month,
        COUNT(DISTINCT cc.customer_unique_id)
            AS active_customers
    FROM customer_cohorts cc
    JOIN customer_activity ca
        ON cc.customer_unique_id = ca.customer_unique_id
       AND ca.activity_month >= cc.cohort_month
    GROUP BY
        cc.cohort_month,
        ca.activity_month
)

SELECT
    DATE_FORMAT(cg.cohort_month, '%Y-%m') AS cohort_month,
    cg.month_number,
    cg.cohort_size,
    COALESCE(ma.active_customers, 0) AS active_customers,

    ROUND(
        COALESCE(ma.active_customers, 0) * 100.0
        / cg.cohort_size,
        2
    ) AS retention_percentage

FROM cohort_grid cg
LEFT JOIN monthly_activity ma
    ON cg.cohort_month = ma.cohort_month
   AND cg.activity_month = ma.activity_month

ORDER BY
    cg.cohort_month,
    cg.month_number;
    
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS total_orders
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
)

SELECT
    COUNT(*) AS total_customers,

    SUM(CASE
        WHEN total_orders = 1 THEN 1
        ELSE 0
    END) AS one_time_customers,

    SUM(CASE
        WHEN total_orders > 1 THEN 1
        ELSE 0
    END) AS repeat_customers,

    ROUND(
        SUM(CASE WHEN total_orders > 1 THEN 1 ELSE 0 END)
        * 100.0 / COUNT(*),
        2
    ) AS repeat_customer_percentage,

    ROUND(AVG(total_orders), 2) AS average_orders_per_customer

FROM customer_orders;

WITH seller_revenue AS (
    SELECT
        seller_id,
        COUNT(DISTINCT order_id) AS total_orders,
        SUM(price + freight_value) AS total_revenue
    FROM order_items
    GROUP BY seller_id
)

SELECT
    seller_id,
    total_orders,
    ROUND(total_revenue, 2) AS total_revenue,

    ROW_NUMBER() OVER (
        ORDER BY total_revenue DESC, seller_id
    ) AS row_num,

    RANK() OVER (
        ORDER BY total_revenue DESC
    ) AS seller_rank,

    DENSE_RANK() OVER (
        ORDER BY total_revenue DESC
    ) AS 'dense_rank'

FROM seller_revenue
ORDER BY total_revenue DESC
LIMIT 20;

WITH seller_revenue AS (
    SELECT
        s.seller_id,
        s.seller_state,
        COUNT(DISTINCT oi.order_id) AS total_orders,
        SUM(oi.price + oi.freight_value) AS total_revenue
    FROM sellers s
    JOIN order_items oi
        ON s.seller_id = oi.seller_id
    GROUP BY
        s.seller_id,
        s.seller_state
),

seller_ranking AS (
    SELECT
        seller_id,
        seller_state,
        total_orders,
        total_revenue,

        RANK() OVER (
            PARTITION BY seller_state
            ORDER BY total_revenue DESC
        ) AS state_rank

    FROM seller_revenue
)

SELECT
    seller_id,
    seller_state,
    total_orders,
    ROUND(total_revenue, 2) AS total_revenue,
    state_rank
FROM seller_ranking
WHERE state_rank <= 5
ORDER BY seller_state, state_rank;

WITH monthly_revenue AS (
    SELECT
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
        SUM(p.payment_value) AS total_revenue
    FROM orders o
    JOIN payments p
        ON o.order_id = p.order_id
    GROUP BY
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')
),

monthly_comparison AS (
    SELECT
        order_month,
        total_revenue,

        LAG(total_revenue) OVER (
            ORDER BY order_month
        ) AS previous_month_revenue

    FROM monthly_revenue
)

SELECT
    order_month,
    ROUND(total_revenue, 2) AS total_revenue,
    ROUND(previous_month_revenue, 2) AS previous_month_revenue,

    ROUND(
        total_revenue - previous_month_revenue, 2
    ) AS revenue_difference

FROM monthly_comparison
ORDER BY order_month;

WITH monthly_revenue AS (
    SELECT
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
        SUM(p.payment_value) AS total_revenue
    FROM orders o
    JOIN payments p
        ON o.order_id = p.order_id
    GROUP BY DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')
)

SELECT
    order_month,
    ROUND(total_revenue, 2) AS monthly_revenue,

    ROUND(
        SUM(total_revenue) OVER (
            ORDER BY order_month
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ), 2
    ) AS cumulative_revenue

FROM monthly_revenue
ORDER BY order_month;


CREATE OR REPLACE VIEW vw_delivery_performance AS
SELECT
    order_id,
    customer_id,
    customer_state,
    customer_city,
    order_purchase_timestamp,
    order_delivered_customer_date,
    order_estimated_delivery_date,

    DATEDIFF(
        DATE(order_delivered_customer_date),
        DATE(order_purchase_timestamp)
    ) AS delivery_days,

    DATEDIFF(
        DATE(order_delivered_customer_date),
        DATE(order_estimated_delivery_date)
    ) AS delay_days,

    CASE
        WHEN DATE(order_delivered_customer_date) >
             DATE(order_estimated_delivery_date)
        THEN 'Late'
        ELSE 'On Time'
    END AS delivery_status

FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL;


SELECT
    delivery_status,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM vw_delivery_performance),
        2
    ) AS percentage,
    ROUND(AVG(delivery_days), 2) AS avg_delivery_days
FROM vw_delivery_performance
GROUP BY delivery_status;


CREATE OR REPLACE VIEW vw_seller_performance AS
SELECT
    oi.seller_id,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS total_orders,

    SUM(
        CASE
            WHEN DATE(o.order_delivered_customer_date) >
                 DATE(o.order_estimated_delivery_date)
            THEN 1
            ELSE 0
        END
    ) AS late_orders,

    ROUND(
        100.0 * SUM(
            CASE
                WHEN DATE(o.order_delivered_customer_date) >
                     DATE(o.order_estimated_delivery_date)
                THEN 1
                ELSE 0
            END
        ) / COUNT(DISTINCT oi.order_id),
        2
    ) AS late_rate,

    ROUND(
        AVG(
            DATEDIFF(
                DATE(o.order_delivered_customer_date),
                DATE(o.order_estimated_delivery_date)
            )
        ),
        2
    ) AS avg_delay_days

FROM order_items oi
JOIN orders o
    ON oi.order_id = o.order_id
JOIN sellers s
    ON oi.seller_id = s.seller_id

WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_estimated_delivery_date IS NOT NULL

GROUP BY
    oi.seller_id,
    s.seller_state;
    

SELECT *
FROM vw_seller_performance
ORDER BY late_rate DESC
LIMIT 10;


CREATE OR REPLACE VIEW vw_seller_performance AS

WITH seller_orders AS (
    SELECT DISTINCT
        oi.seller_id,
        oi.order_id
    FROM order_items oi
),

seller_delivery AS (
    SELECT
        so.seller_id,
        s.seller_state,
        so.order_id,

        DATEDIFF(
            DATE(o.order_delivered_customer_date),
            DATE(o.order_estimated_delivery_date)
        ) AS delay_days

    FROM seller_orders so
    JOIN sellers s
        ON so.seller_id = s.seller_id
    JOIN orders o
        ON so.order_id = o.order_id

    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL
)

SELECT
    seller_id,
    seller_state,
    COUNT(*) AS total_orders,

    SUM(
        CASE WHEN delay_days > 0 THEN 1 ELSE 0 END
    ) AS late_orders,

    ROUND(
        100.0 * SUM(
            CASE WHEN delay_days > 0 THEN 1 ELSE 0 END
        ) / COUNT(*),
        2
    ) AS late_rate,

    ROUND(AVG(delay_days), 2) AS avg_delay_days

FROM seller_delivery
GROUP BY seller_id, seller_state;


SELECT *
FROM vw_seller_performance
ORDER BY late_rate DESC
LIMIT 10;


CREATE OR REPLACE VIEW vw_state_delivery_performance AS
SELECT
    customer_state,
    COUNT(*) AS total_orders,

    SUM(
        CASE
            WHEN DATE(order_delivered_customer_date) >
                 DATE(order_estimated_delivery_date)
            THEN 1
            ELSE 0
        END
    ) AS late_orders,

    ROUND(
        100.0 * SUM(
            CASE
                WHEN DATE(order_delivered_customer_date) >
                     DATE(order_estimated_delivery_date)
                THEN 1
                ELSE 0
            END
        ) / COUNT(*),
        2
    ) AS late_rate,

    ROUND(
        AVG(
            DATEDIFF(
                DATE(order_delivered_customer_date),
                DATE(order_estimated_delivery_date)
            )
        ),
        2
    ) AS avg_days_vs_estimate

FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL

GROUP BY customer_state;


SELECT *
FROM vw_state_delivery_performance
ORDER BY late_rate DESC;



CREATE OR REPLACE VIEW vw_monthly_delivery_trend AS
SELECT
    DATE_FORMAT(
        order_purchase_timestamp,
        '%Y-%m'
    ) AS purchase_month,

    COUNT(*) AS total_orders,

    SUM(
        CASE
            WHEN DATE(order_delivered_customer_date) >
                 DATE(order_estimated_delivery_date)
            THEN 1
            ELSE 0
        END
    ) AS late_orders,

    SUM(
        CASE
            WHEN DATE(order_delivered_customer_date) <=
                 DATE(order_estimated_delivery_date)
            THEN 1
            ELSE 0
        END
    ) AS on_time_orders,

    ROUND(
        100.0 * SUM(
            CASE
                WHEN DATE(order_delivered_customer_date) >
                     DATE(order_estimated_delivery_date)
                THEN 1
                ELSE 0
            END
        ) / COUNT(*),
        2
    ) AS late_rate,

    ROUND(
        AVG(
            DATEDIFF(
                DATE(order_delivered_customer_date),
                DATE(order_purchase_timestamp)
            )
        ),
        2
    ) AS avg_delivery_days

FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL

GROUP BY DATE_FORMAT(
    order_purchase_timestamp,
    '%Y-%m'
);


SELECT *
FROM vw_monthly_delivery_trend
ORDER BY purchase_month;


CREATE OR REPLACE VIEW vw_customer_review_performance AS

SELECT
    dp.delivery_status,

    COUNT(DISTINCT dp.order_id) AS total_orders,

    COUNT(DISTINCT r.order_id) AS reviewed_orders,

    ROUND(
        AVG(r.review_score),
        2
    ) AS avg_review_score,

    SUM(
        CASE WHEN r.review_score = 1 THEN 1 ELSE 0 END
    ) AS score_1_orders,

    SUM(
        CASE WHEN r.review_score = 2 THEN 1 ELSE 0 END
    ) AS score_2_orders,

    SUM(
        CASE WHEN r.review_score = 3 THEN 1 ELSE 0 END
    ) AS score_3_orders,

    SUM(
        CASE WHEN r.review_score = 4 THEN 1 ELSE 0 END
    ) AS score_4_orders,

    SUM(
        CASE WHEN r.review_score = 5 THEN 1 ELSE 0 END
    ) AS score_5_orders

FROM vw_delivery_performance dp

LEFT JOIN reviews r
    ON dp.order_id = r.order_id

GROUP BY dp.delivery_status;


SELECT *
FROM vw_customer_review_performance;



CREATE OR REPLACE VIEW vw_category_delivery_performance AS

WITH order_categories AS (
    SELECT DISTINCT
        oi.order_id,
        p.product_category_english AS product_category
    FROM order_items oi
    JOIN products p
        ON oi.product_id = p.product_id
),

category_delivery AS (
    SELECT
        oc.product_category,
        dp.order_id,
        dp.delivery_status,
        dp.delay_days,
        dp.delivery_days
    FROM order_categories oc
    JOIN vw_delivery_performance dp
        ON oc.order_id = dp.order_id
)

SELECT
    product_category,
    COUNT(*) AS total_orders,

    SUM(
        CASE WHEN delivery_status = 'Late'
             THEN 1 ELSE 0 END
    ) AS late_orders,

    ROUND(
        100.0 * SUM(
            CASE WHEN delivery_status = 'Late'
                 THEN 1 ELSE 0 END
        ) / COUNT(*),
        2
    ) AS late_rate,

    ROUND(AVG(delivery_days), 2) AS avg_delivery_days,

    ROUND(AVG(delay_days), 2) AS avg_days_vs_estimate

FROM category_delivery
GROUP BY product_category;



SELECT *
FROM vw_category_delivery_performance
WHERE total_orders >= 100
ORDER BY late_rate DESC
LIMIT 15;

CREATE OR REPLACE VIEW vw_executive_kpis AS
SELECT
    COUNT(*) AS total_orders,

    COUNT(total_payment) AS orders_with_payment,

    ROUND(SUM(total_payment), 2) AS total_revenue,

    ROUND(
        SUM(total_payment) / NULLIF(COUNT(total_payment), 0),
        2
    ) AS average_order_value,

    SUM(
        CASE
            WHEN order_status = 'delivered'
             AND order_delivered_customer_date IS NOT NULL
             AND order_estimated_delivery_date IS NOT NULL
            THEN 1 ELSE 0
        END
    ) AS eligible_delivered_orders,

    SUM(
        CASE
            WHEN order_status = 'delivered'
             AND order_delivered_customer_date IS NOT NULL
             AND order_estimated_delivery_date IS NOT NULL
             AND DATE(order_delivered_customer_date) >
                 DATE(order_estimated_delivery_date)
            THEN 1 ELSE 0
        END
    ) AS late_orders,

    ROUND(
        100.0 * SUM(
            CASE
                WHEN order_status = 'delivered'
                 AND order_delivered_customer_date IS NOT NULL
                 AND order_estimated_delivery_date IS NOT NULL
                 AND DATE(order_delivered_customer_date) >
                     DATE(order_estimated_delivery_date)
                THEN 1 ELSE 0
            END
        ) / NULLIF(SUM(
            CASE
                WHEN order_status = 'delivered'
                 AND order_delivered_customer_date IS NOT NULL
                 AND order_estimated_delivery_date IS NOT NULL
                THEN 1 ELSE 0
            END
        ), 0),
        2
    ) AS late_delivery_rate,

    ROUND(AVG(average_review_score), 2) AS average_review_score

FROM orders;

SELECT * FROM vw_executive_kpis;

CREATE OR REPLACE VIEW vw_monthly_delivery_trend AS
SELECT
    DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS purchase_month,

    YEAR(order_purchase_timestamp) * 100
        + MONTH(order_purchase_timestamp) AS month_sort,

    COUNT(*) AS total_orders,

    SUM(
        CASE
            WHEN DATE(order_delivered_customer_date) >
                 DATE(order_estimated_delivery_date)
            THEN 1 ELSE 0
        END
    ) AS late_orders,

    SUM(
        CASE
            WHEN DATE(order_delivered_customer_date) <=
                 DATE(order_estimated_delivery_date)
            THEN 1 ELSE 0
        END
    ) AS on_time_orders,

    ROUND(
        100.0 * SUM(
            CASE
                WHEN DATE(order_delivered_customer_date) >
                     DATE(order_estimated_delivery_date)
                THEN 1 ELSE 0
            END
        ) / COUNT(*), 2
    ) AS late_rate,

    ROUND(
        AVG(DATEDIFF(
            DATE(order_delivered_customer_date),
            DATE(order_purchase_timestamp)
        )), 2
    ) AS avg_delivery_days

FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL
GROUP BY
    DATE_FORMAT(order_purchase_timestamp, '%Y-%m'),
    YEAR(order_purchase_timestamp),
    MONTH(order_purchase_timestamp);


CREATE OR REPLACE VIEW vw_monthly_delivery_trend AS
SELECT
    DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS purchase_month,

    MAX(
        YEAR(order_purchase_timestamp) * 100
        + MONTH(order_purchase_timestamp)
    ) AS month_sort,

    COUNT(*) AS total_orders,

    SUM(
        CASE
            WHEN DATE(order_delivered_customer_date) >
                 DATE(order_estimated_delivery_date)
            THEN 1 ELSE 0
        END
    ) AS late_orders,

    SUM(
        CASE
            WHEN DATE(order_delivered_customer_date) <=
                 DATE(order_estimated_delivery_date)
            THEN 1 ELSE 0
        END
    ) AS on_time_orders,

    ROUND(
        100.0 * SUM(
            CASE
                WHEN DATE(order_delivered_customer_date) >
                     DATE(order_estimated_delivery_date)
                THEN 1 ELSE 0
            END
        ) / COUNT(*), 2
    ) AS late_rate,

    ROUND(
        AVG(
            DATEDIFF(
                DATE(order_delivered_customer_date),
                DATE(order_purchase_timestamp)
            )
        ), 2
    ) AS avg_delivery_days

FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL

GROUP BY DATE_FORMAT(order_purchase_timestamp, '%Y-%m');


SELECT *
FROM vw_monthly_delivery_trend
ORDER BY month_sort;


SELECT
    seller_id,
    seller_state,
    total_orders,
    late_orders,
    late_rate,
    avg_delay_days
FROM vw_seller_performance
WHERE total_orders >= 50
ORDER BY late_rate DESC
LIMIT 10;

CREATE OR REPLACE VIEW vw_customer_repeat_segments AS
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders,
        SUM(o.total_payment) AS total_spend
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    WHERE o.total_payment IS NOT NULL
    GROUP BY c.customer_unique_id
)
SELECT
    customer_unique_id,
    total_orders,
    total_spend,
    CASE
        WHEN total_orders = 1 THEN 'One-time Customer'
        WHEN total_orders = 2 THEN 'Two Orders'
        ELSE 'Repeat Customer (3+)'
    END AS customer_segment
FROM customer_orders;

SELECT
    customer_segment,
    COUNT(*) AS customers,
    ROUND(AVG(total_spend), 2) AS average_spend
FROM vw_customer_repeat_segments
GROUP BY customer_segment;

CREATE OR REPLACE VIEW vw_customer_value_segments AS
WITH customer_spend AS (
    SELECT
        c.customer_unique_id,
        SUM(o.total_payment) AS total_spend
    FROM customers c
    JOIN orders o
        ON c.customer_id = o.customer_id
    WHERE o.total_payment IS NOT NULL
    GROUP BY c.customer_unique_id
),
customer_segments AS (
    SELECT
        customer_unique_id,
        total_spend,
        CASE
            WHEN total_spend < 100 THEN 'Low Value'
            WHEN total_spend < 500 THEN 'Medium Value'
            WHEN total_spend < 1000 THEN 'High Value'
            ELSE 'Very High Value'
        END AS customer_segment
    FROM customer_spend
)
SELECT
    customer_unique_id,
    total_spend,
    customer_segment
FROM customer_segments;

SELECT
    customer_segment,
    COUNT(*) AS customers,
    ROUND(AVG(total_spend), 2) AS average_spend,
    ROUND(SUM(total_spend), 2) AS total_revenue
FROM vw_customer_value_segments
GROUP BY customer_segment
ORDER BY AVG(total_spend);

SELECT
    order_id,
    order_status,
    customer_state,
    order_purchase_timestamp,
    order_estimated_delivery_date,
    order_delivered_customer_date
FROM orders
WHERE order_status = 'delivered'
  AND order_approved_at IS NOT NULL
  AND order_delivered_customer_date IS NOT NULL
LIMIT 10;

SELECT
    order_id,
    order_status,
    order_purchase_timestamp,
    order_delivered_customer_date,
    order_estimated_delivery_date
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
LIMIT 5;