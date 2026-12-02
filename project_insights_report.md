# E-Commerce Sales Analysis — Project Insights Report

## 1. Project overview

This project analyzes the Brazilian E-Commerce Public Dataset by Olist. The analysis uses cleaned CSV data imported into SQLite and answers ten business questions covering sales, orders, customers, products, sellers, delivery, payments, and customer satisfaction.

The dataset is historical and primarily covers 2016–2018.

## 2. Executive summary

The SQL analysis reports the following headline metrics:

| Metric | Result |
|---|---:|
| Gross merchandise value (GMV) | R$15,419,773.75 |
| Delivered orders | 96,478 |
| Average order value (AOV) | R$159.83 |
| Unique customers | 93,358 |
| Repeat customer rate | 3.00% |
| On-time delivery rate | 91.89% |
| Credit-card share of payment value | 78.46% |

**Definitions used in this project**
- GMV: sum of product price and freight value for delivered orders.
- AOV: GMV divided by the number of distinct delivered orders.
- Product revenue: sum of product price, excluding freight.
- Payment-method share: share of total payment value, rather than share of orders.

## 3. Key findings

### Sales performance
The delivered-order GMV is approximately R$15.42 million across 96,478 delivered orders. The reported AOV is R$159.83. Product sales account for approximately R$13.22 million, while freight contributes approximately R$2.20 million.

### Product performance
Health & Beauty is the highest-revenue product category in the selected category analysis, with revenue of approximately R$1.23 million.

### Customer behavior
The analysis identifies 93,358 unique customers and a repeat-customer rate of 3.00%. The RFM query groups customers using historical recency, frequency, and monetary behavior. These are descriptive segments, not predictions of future customer value.

### Delivery and satisfaction
The reported on-time delivery rate is 91.89%. The late-delivery comparison examines how review scores differ between late and on-time deliveries. This is an association in the observed data and does not establish that late delivery caused a lower review score.

### Payment behavior
Credit cards account for 78.46% of payment value in the selected payment analysis. This is a value-based share. A single order may contain multiple payment records or payment types.

## 4. Business questions answered

1. What is the overall executive sales summary?
2. How does revenue change month over month?
3. What does the order-status funnel and cancellation rate look like?
4. Which product categories generate the most revenue?
5. How many unique customers are there, and what is the repeat-customer rate?
6. How are customers distributed across RFM segments?
7. Which sellers generate the highest product revenue?
8. What are the overall delivery speed and on-time delivery rate?
9. Which payment methods contribute the most payment value?
10. How does late delivery relate to customer satisfaction scores?

## 5. Data and analytical considerations

- The project uses nine cleaned source tables: customers, geolocation, order items, payments, reviews, orders, products, sellers, and product-category translation.
- Order items, payments, and reviews can have multiple records per order. They must be aggregated at the appropriate grain before being joined; otherwise, joins can multiply rows and inflate totals.
- GMV includes freight; product revenue does not.
- The source data does not provide cost of goods sold (COGS), so profit and profit margin are not calculated.
- The delivery analysis uses 96,470 orders with usable delivery timestamps, which is eight fewer than the 96,478 delivered orders in the executive summary.
- The monthly revenue output contains 23 available months. Missing months are not filled with assumed values.
- Geolocation summaries based on postal-code coordinates are approximations, not exact geographic centroids.

## 6. Recommendations for business teams

These are areas suggested for further investigation, not causal conclusions:

1. **Customer retention:** investigate why the observed repeat-customer rate is low and test retention campaigns using a suitable follow-up dataset.
2. **Delivery operations:** examine late deliveries by seller, region, and product category to identify operational bottlenecks.
3. **Customer experience:** review low-score orders alongside delivery performance and other order attributes.
4. **Product strategy:** examine the strongest categories and sellers in more detail before making assortment or promotional decisions.
5. **Payment experience:** monitor payment value and transaction mix when evaluating checkout options.

## 7. Limitations

- The dataset is historical (primarily 2016–2018) and should not be interpreted as a picture of today's e-commerce market.
- The analysis is descriptive, not predictive.
- Observed relationships do not establish causation.
- No profit or margin analysis is possible without cost data.
- Some metrics use different populations because of missing timestamps or different metric definitions.

## 8. Conclusion

The project demonstrates a practical analytics workflow: data cleaning, SQLite database preparation, SQL-based business analysis, result exports, and an interactive HTML dashboard. It provides a structured view of Olist's historical sales and operations while documenting the assumptions and limitations behind the metrics.
