
import streamlit as st
import pandas as pd
import mysql.connector
import plotly.express as px
from pathlib import Path
import joblib
import json

# =========================================================
# PAGE CONFIGURATION
# =========================================================

st.set_page_config(
    page_title="PulseRoute | Analytics Control Tower",
    page_icon="📦",
    layout="wide"
)

st.title("📦 PulseRoute")
st.caption("Marketplace Delivery & Customer Experience Control Tower")
st.markdown("---")


# =========================================================
# DATABASE CONNECTION
# =========================================================

def get_connection():
    return mysql.connector.connect(
        host="localhost",
        user="root",
        password="YOUR SQL PASSWORD",
        database="pulseroute_db"
    )


@st.cache_data(ttl=300)
def load_data(query):
    connection = get_connection()
    try:
        return pd.read_sql(query, connection)
    finally:
        connection.close()


def load_view(view_name):
    # Only use view names defined inside this application.
    allowed_views = {
        "vw_executive_kpis",
        "vw_monthly_delivery_trend",
        "vw_state_delivery_performance",
        "vw_seller_performance",
        "vw_customer_review_performance",
        "vw_category_delivery_performance",
        "vw_customer_repeat_segments",
        "vw_customer_value_segments"
    }

    if view_name not in allowed_views:
        raise ValueError("Unapproved database view")

    return load_data(f"SELECT * FROM {view_name}")


def find_column(df, candidates):
    for candidate in candidates:
        if candidate in df.columns:
            return candidate
    return None


def show_message_if_empty(df, message):
    if df.empty:
        st.info(message)
        return True
    return False


# =========================================================
# SIDEBAR FILTERS
# =========================================================

st.sidebar.title("🔎 Dashboard Filters")

try:
    filter_data = load_data("""
        SELECT
            DATE(order_purchase_timestamp) AS purchase_date,
            customer_state
        FROM orders
        WHERE order_purchase_timestamp IS NOT NULL
    """)

    filter_data["purchase_date"] = pd.to_datetime(
        filter_data["purchase_date"]
    )

    min_date = filter_data["purchase_date"].min().date()
    max_date = filter_data["purchase_date"].max().date()

    selected_dates = st.sidebar.date_input(
        "Purchase date range",
        value=(min_date, max_date),
        min_value=min_date,
        max_value=max_date
    )

    states = sorted(
        filter_data["customer_state"].dropna().unique().tolist()
    )

    selected_states = st.sidebar.multiselect(
        "Customer states",
        states,
        default=[]
    )

except Exception as error:
    st.sidebar.warning(f"Filters unavailable: {error}")
    selected_dates = None
    selected_states = []


# =========================================================
# 1. EXECUTIVE OVERVIEW
# =========================================================

st.header("1. Executive Overview")

try:
    kpi = load_view("vw_executive_kpis")

    if not show_message_if_empty(kpi, "No executive KPI data found."):
        row = kpi.iloc[0]

        c1, c2, c3 = st.columns(3)
        c1.metric("Total Orders", f"{row['total_orders']:,.0f}")
        c2.metric("Total Revenue", f"R$ {row['total_revenue']:,.2f}")
        c3.metric("Average Order Value", f"R$ {row['average_order_value']:,.2f}")

        c4, c5, c6 = st.columns(3)
        c4.metric("Late Delivery Rate", f"{row['late_delivery_rate']:.2f}%")
        c5.metric("Late Orders", f"{row['late_orders']:,.0f}")
        c6.metric("Average Review Score", f"{row['average_review_score']:.2f}/5")

except Exception as error:
    st.error(f"Executive overview error: {error}")


# =========================================================
# 2. DELIVERY PERFORMANCE
# =========================================================

st.markdown("---")
st.header("2. Delivery Performance Analysis")

try:
    monthly = load_view("vw_monthly_delivery_trend")

    if not show_message_if_empty(monthly, "No monthly delivery data found."):
        if "total_orders" in monthly.columns:
            monthly = monthly[monthly["total_orders"] >= 100]

        sort_col = find_column(monthly, ["month_sort"])
        if sort_col:
            monthly = monthly.sort_values(sort_col)

        fig = px.line(
            monthly,
            x="purchase_month",
            y="late_rate",
            markers=True,
            title="Monthly Late Delivery Rate",
            labels={
                "purchase_month": "Purchase Month",
                "late_rate": "Late Delivery Rate (%)"
            }
        )
        fig.update_layout(template="plotly_white")
        st.plotly_chart(fig, use_container_width=True)

    state = load_view("vw_state_delivery_performance")

    if not show_message_if_empty(state, "No state delivery data found."):
        if "total_orders" in state.columns:
            state = state[state["total_orders"] >= 100]

        state = state.sort_values("late_rate", ascending=True)

        fig = px.bar(
            state,
            x="late_rate",
            y="customer_state",
            orientation="h",
            title="Late Delivery Rate by Customer State",
            hover_data=["total_orders", "late_orders"],
            labels={
                "late_rate": "Late Delivery Rate (%)",
                "customer_state": "Customer State"
            }
        )
        fig.update_layout(template="plotly_white")
        st.plotly_chart(fig, use_container_width=True)

except Exception as error:
    st.error(f"Delivery analysis error: {error}")


# =========================================================
# 3. SELLER PERFORMANCE
# =========================================================

st.markdown("---")
st.header("3. Seller Performance Analysis")

try:
    seller = load_view("vw_seller_performance")

    if not show_message_if_empty(seller, "No seller performance data found."):
        seller = seller[seller["total_orders"] >= 50]
        seller = seller.sort_values(
            "late_rate", ascending=False
        ).head(10)

        fig = px.bar(
            seller.sort_values("late_rate"),
            x="late_rate",
            y="seller_id",
            orientation="h",
            title="Top 10 Sellers by Late Delivery Rate",
            hover_data=["total_orders", "late_orders"],
            labels={
                "late_rate": "Late Delivery Rate (%)",
                "seller_id": "Seller ID"
            }
        )
        fig.update_layout(template="plotly_white")
        st.plotly_chart(fig, use_container_width=True)

except Exception as error:
    st.error(f"Seller analysis error: {error}")


# =========================================================
# 4. CUSTOMER SATISFACTION
# =========================================================

st.markdown("---")
st.header("4. Customer Satisfaction Analysis")

try:
    reviews = load_view("vw_customer_review_performance")

    if not show_message_if_empty(reviews, "No customer review data found."):
        status_col = find_column(
            reviews,
            ["delivery_status", "delivery_category", "order_delivery_status"]
        )
        score_col = find_column(
            reviews,
            ["average_review_score", "avg_review_score", "average_score", "avg_score"]
        )

        if status_col and score_col:
            fig = px.bar(
                reviews,
                x=status_col,
                y=score_col,
                color=status_col,
                title="Customer Satisfaction by Delivery Status",
                labels={
                    status_col: "Delivery Status",
                    score_col: "Average Review Score"
                }
            )
            fig.update_layout(template="plotly_white", showlegend=False)
            st.plotly_chart(fig, use_container_width=True)
        else:
            st.dataframe(reviews, use_container_width=True)
            st.caption(
                "Review view columns do not match the expected chart fields. "
                "Showing the available data instead."
            )

except Exception as error:
    st.error(f"Customer satisfaction error: {error}")


# =========================================================
# 5. PRODUCT CATEGORY PERFORMANCE
# =========================================================

st.markdown("---")
st.header("5. Product Category Performance")

try:
    category = load_view("vw_category_delivery_performance")

    if not show_message_if_empty(category, "No category data found."):
        category_col = find_column(
            category,
            ["product_category_name_english", "product_category", "category", "category_name"]
        )
        rate_col = find_column(
            category,
            ["late_rate", "late_delivery_rate"]
        )

        if category_col and rate_col:
            category = category.sort_values(
                rate_col, ascending=False
            ).head(15)

            fig = px.bar(
                category.sort_values(rate_col),
                x=rate_col,
                y=category_col,
                orientation="h",
                title="Late Delivery Rate by Product Category",
                labels={
                    rate_col: "Late Delivery Rate (%)",
                    category_col: "Product Category"
                }
            )
            fig.update_layout(template="plotly_white")
            st.plotly_chart(fig, use_container_width=True)
        else:
            st.dataframe(category, use_container_width=True)

except Exception as error:
    st.error(f"Category analysis error: {error}")


# =========================================================
# 6. CUSTOMER RETENTION
# =========================================================

st.markdown("---")
st.header("6. Customer Retention Analysis")

try:
    repeat = load_view("vw_customer_repeat_segments")

    if not show_message_if_empty(repeat, "No customer repeat-purchase data found."):
        segment_col = find_column(
            repeat,
            ["customer_segment", "repeat_segment", "purchase_segment", "segment"]
        )
        count_col = find_column(
            repeat,
            ["customer_count", "total_customers", "customers", "count"]
        )

        if segment_col and count_col:
            fig = px.pie(
                repeat,
                names=segment_col,
                values=count_col,
                hole=0.45,
                title="Customer Repeat-Purchase Segmentation"
            )
            fig.update_layout(template="plotly_white")
            st.plotly_chart(fig, use_container_width=True)
        else:
            st.dataframe(repeat, use_container_width=True)

except Exception as error:
    st.error(f"Customer retention error: {error}")


# =========================================================
# 7. CUSTOMER VALUE SEGMENTATION
# =========================================================

st.markdown("---")
st.header("7. Customer Value Segmentation")

try:
    value = load_view("vw_customer_value_segments")

    if not show_message_if_empty(value, "No customer value data found."):
        segment_col = find_column(
            value,
            ["value_segment", "customer_segment", "segment"]
        )
        count_col = find_column(
            value,
            ["customer_count", "total_customers", "customers", "count"]
        )

        if segment_col and count_col:
            fig = px.bar(
                value,
                x=segment_col,
                y=count_col,
                color=segment_col,
                title="Customers by Value Segment",
                labels={
                    segment_col: "Customer Segment",
                    count_col: "Number of Customers"
                }
            )
            fig.update_layout(template="plotly_white", showlegend=False)
            st.plotly_chart(fig, use_container_width=True)
        else:
            st.dataframe(value, use_container_width=True)

except Exception as error:
    st.error(f"Customer value analysis error: {error}")



# =========================================================
# 8. ORDER INVESTIGATION + UPDATED ML RISK PREDICTION
# =========================================================

st.markdown("---")
st.header("8. Order Investigation")
st.write(
    "Search an order to investigate its delivery details "
    "and experimental late-delivery risk."
)

order_id = st.text_input("Enter an Order ID")

PROJECT_PATH = Path(__file__).resolve().parents[1]
MODEL_PATH = PROJECT_PATH / "ml" / "late_delivery_model.pkl"
FEATURE_PATH = PROJECT_PATH / "ml" / "model_features.json"


@st.cache_resource
def load_risk_model():
    """Load the saved preprocessing + Logistic Regression pipeline."""
    if not MODEL_PATH.exists() or not FEATURE_PATH.exists():
        return None, None

    model = joblib.load(MODEL_PATH)
    with open(FEATURE_PATH, "r", encoding="utf-8") as file:
        model_info = json.load(file)

    return model, model_info


def get_order_prediction_data(search_order_id):
    query = """
    SELECT
        o.order_id,
        o.order_status,
        o.order_purchase_timestamp,
        o.order_approved_at,
        o.order_estimated_delivery_date,
        o.order_delivered_customer_date,
        o.customer_state,

        COALESCE(p.total_payment, 0) AS total_payment,
        COALESCE(p.payment_records, 0) AS payment_records,
        COALESCE(p.payment_methods, 0) AS payment_methods,
        COALESCE(p.total_installments, 0) AS total_installments,

        COALESCE(i.seller_count, 0) AS seller_count,
        COALESCE(i.product_count, 0) AS product_count,
        COALESCE(i.total_items, 0) AS total_items,
        COALESCE(i.item_value, 0) AS item_value,
        COALESCE(i.freight_value, 0) AS freight_value,
        COALESCE(i.seller_state_count, 0) AS seller_state_count,
        COALESCE(i.has_same_state_seller, 0) AS has_same_state_seller

    FROM orders o

    LEFT JOIN (
        SELECT
            order_id,
            SUM(payment_value) AS total_payment,
            COUNT(*) AS payment_records,
            COUNT(DISTINCT payment_type) AS payment_methods,
            SUM(payment_installments) AS total_installments
        FROM payments
        GROUP BY order_id
    ) p ON o.order_id = p.order_id

    LEFT JOIN (
        SELECT
            oi.order_id,
            COUNT(DISTINCT oi.seller_id) AS seller_count,
            COUNT(DISTINCT oi.product_id) AS product_count,
            COUNT(*) AS total_items,
            SUM(oi.price) AS item_value,
            SUM(oi.freight_value) AS freight_value,
            COUNT(DISTINCT s.seller_state) AS seller_state_count,
            MAX(
                CASE
                    WHEN s.seller_state = o2.customer_state THEN 1
                    ELSE 0
                END
            ) AS has_same_state_seller
        FROM order_items oi
        JOIN sellers s ON oi.seller_id = s.seller_id
        JOIN orders o2 ON oi.order_id = o2.order_id
        GROUP BY oi.order_id
    ) i ON o.order_id = i.order_id

    WHERE o.order_id = %s
    """

    connection = get_connection()
    try:
        return pd.read_sql(query, connection, params=(search_order_id,))
    finally:
        connection.close()


def create_model_features(order, feature_names):
    """Build the same 22 original features used when training the pipeline."""
    purchase = pd.to_datetime(order["order_purchase_timestamp"], errors="coerce")
    approved = pd.to_datetime(order["order_approved_at"], errors="coerce")
    estimated = pd.to_datetime(order["order_estimated_delivery_date"], errors="coerce")

    if pd.isna(purchase):
        raise ValueError("This order has no valid purchase timestamp.")

    approval_missing = int(pd.isna(approved))
    approval_delay = (
        (approved - purchase).total_seconds() / 3600
        if not approval_missing else 0.0
    )
    estimated_days = (
        (estimated - purchase).total_seconds() / 86400
        if pd.notna(estimated) else 0.0
    )

    features = {
        "purchase_year": purchase.year,
        "purchase_month": purchase.month,
        "purchase_day": purchase.day,
        "purchase_hour": purchase.hour,
        "purchase_weekday": purchase.weekday(),
        "is_weekend": int(purchase.weekday() >= 5),
        "approval_delay_hours": approval_delay,
        "approval_delay_missing": approval_missing,
        "estimated_delivery_days": estimated_days,
        "total_payment": float(order["total_payment"]),
        "payment_records": int(order["payment_records"]),
        "payment_methods": int(order["payment_methods"]),
        "total_installments": float(order["total_installments"]),
        "payment_info_missing": int(order["payment_records"] == 0),
        "seller_count": int(order["seller_count"]),
        "product_count": int(order["product_count"]),
        "total_items": int(order["total_items"]),
        "item_value": float(order["item_value"]),
        "freight_value": float(order["freight_value"]),
        "seller_state_count": int(order["seller_state_count"]),
        "has_same_state_seller": int(order["has_same_state_seller"]),
        "customer_state": str(order["customer_state"])
    }

    missing_features = [name for name in feature_names if name not in features]
    unexpected_features = [name for name in features if name not in feature_names]
    if missing_features or unexpected_features:
        raise ValueError(
            f"Model feature mismatch. Missing: {missing_features}; "
            f"Unexpected: {unexpected_features}"
        )

    # Preserve the exact feature order saved during training.
    return pd.DataFrame([[features[name] for name in feature_names]],
                        columns=feature_names)


if order_id.strip():
    try:
        order_data = get_order_prediction_data(order_id.strip())

        if order_data.empty:
            st.warning("No matching order found.")
        else:
            order = order_data.iloc[0]

            st.subheader("Order Details")
            col1, col2, col3 = st.columns(3)
            col1.metric("Order Status", str(order["order_status"]))
            col2.metric("Customer State", str(order["customer_state"]))
            col3.metric("Total Items", int(order["total_items"]))

            st.write("Purchase Date:", order["order_purchase_timestamp"])
            st.write("Estimated Delivery:", order["order_estimated_delivery_date"])
            st.write("Actual Delivery:", order["order_delivered_customer_date"])

            # Actual outcome is displayed for investigation only; it is NOT a model input.
            actual = pd.to_datetime(
                order["order_delivered_customer_date"], errors="coerce"
            )
            estimated = pd.to_datetime(
                order["order_estimated_delivery_date"], errors="coerce"
            )

            if pd.notna(actual) and pd.notna(estimated):
                actual_delay = (actual.normalize() - estimated.normalize()).days
                if actual_delay > 0:
                    st.error(f"Actual result: Delivered {actual_delay} days late.")
                else:
                    st.success(
                        f"Actual result: Delivered {abs(actual_delay)} days early or on time."
                    )
            else:
                st.info("Actual delivery outcome is not available.")

            st.markdown("---")
            st.subheader("Experimental Late-Delivery Risk")

            risk_model, model_info = load_risk_model()
            if risk_model is not None and model_info is not None:
                threshold = float(model_info["threshold"])
                feature_names = model_info["features"]

                X_order = create_model_features(order, feature_names)

                # Show the exact 22 input values used for this prediction.
                # This helps validate Streamlit inference against notebook features.
                with st.expander("Inspect the 22 model input features"):
                    feature_inspection = X_order.T.reset_index()
                    feature_inspection.columns = ["Feature", "Input Value"]
                    st.dataframe(feature_inspection, use_container_width=True, hide_index=True)

                probability = float(risk_model.predict_proba(X_order)[0, 1])
                is_flagged = probability >= threshold

                st.metric(
                    "Estimated Late-Delivery Probability",
                    f"{probability * 100:.2f}%"
                )

                if is_flagged:
                    st.error(
                        "FLAGGED FOR REVIEW: The experimental model estimates "
                        "risk above the selected threshold."
                    )
                else:
                    st.success(
                        "NOT FLAGGED: The estimated risk is below the selected threshold."
                    )

                st.progress(max(0.0, min(probability, 1.0)))
                st.caption(
                    f"Decision threshold: {threshold:.2f} | "
                    f"Input features: {len(feature_names)} | "
                    "Experimental prioritization signal, not a guaranteed prediction."
                )

                # For historical delivered orders, compare prediction with outcome.
                if pd.notna(actual) and pd.notna(estimated):
                    actual_was_late = (actual.normalize() - estimated.normalize()).days > 0
                    if is_flagged and not actual_was_late:
                        st.warning(
                            "Historical check: this order was flagged, but its actual "
                            "delivery was early/on time (false positive for this example)."
                        )
                    elif not is_flagged and actual_was_late:
                        st.warning(
                            "Historical check: this order was not flagged, but its actual "
                            "delivery was late (missed late order for this example)."
                        )
                    else:
                        st.info("Historical prediction agrees with this order's recorded outcome.")
            else:
                st.warning(
                    "Model files are missing. Check the project's ml directory."
                )

    except Exception as error:
        st.error(f"Order investigation failed: {error}")


st.markdown("---")
st.header("9. Experimental Late-Delivery Risk Model")
st.warning(
    "The calibrated model has limited late-delivery detection performance. "
    "Use its score as an experimental prioritization signal, not as a definitive "
    "delivery prediction or an automatic operational decision."
)

risk_model, model_info = load_risk_model()
if risk_model is not None:
    st.success(
        f"Saved {model_info.get('model_type', 'calibrated model')} is available. "
        f"Features: {len(model_info['features'])} | "
        f"Threshold: {model_info['threshold']:.2f}"
    )

    with st.expander("Final model evaluation (chronological test set)"):
        metric_col1, metric_col2, metric_col3 = st.columns(3)
        metric_col1.metric("Precision (late class)", "17.22%")
        metric_col2.metric("Recall (late class)", "32.28%")
        metric_col3.metric("F1-score (late class)", "0.22")

        metric_col4, metric_col5, metric_col6 = st.columns(3)
        metric_col4.metric("ROC-AUC", "0.6929")
        metric_col5.metric("PR-AUC", "0.1589")
        metric_col6.metric("Brier Score", "0.0619")

        st.caption(
            "Test set: 19,294 orders. At threshold 0.12, 2,502 orders were flagged; "
            "431 of 1,335 actual late orders were identified. "
            "These metrics describe historical test performance, not guaranteed future performance."
        )
else:
    st.info("Model not found. Check the ml directory and model files.")
