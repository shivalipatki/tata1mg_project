# tata1mg_project
MySQL 8.0 project using simulated Tata 1mg data to analyze order volume, revenue, express delivery delays, regional sales trends, and weekly fever-panel bookings.
This MySQL 8.0+ project uses simulated teaching data for pharmacy orders, lab bookings, and consultations, covering January 1, 2025 through October 31, 2026. The dataset script credits `@analyticswithayushi` and states that the project is unaffiliated with Tata 1mg.

## SQL files

| File | Purpose |
| --- | --- |
| [tata1mg_db.sql](tata1mg_db.sql) | Creates and populates the `tata1mg_db` database. |
| [tata1mg_project.sql](tata1mg_project.sql) | Selects `tata1mg_db` and runs the analysis queries. |

Run `tata1mg_db.sql` first, then `tata1mg_project.sql`. The setup script drops any existing `tata1mg_db` before recreating it.

## Analysis

| Question | What the SQL calculates |
| --- | --- |
| October 2026 at a glance | Total orders, delivered orders, revenue from delivered orders, and average order value across all October orders. |
| Where orders come from | The 10 cities with the most orders and each city's percentage of all orders. The order's city comes from the customer record. |
| The 60-minute promise | By city, the percentage of express orders with a recorded delivery time that took more than 60 minutes. |
| Fever & Cold sales by region | September–October sales for 2025 and 2026 and year-over-year growth by region, using fulfilled items on delivered orders. The project contains two versions of the query. |
| Weekly Fever Panel bookings | Counts bookings by city and week starting August 1, 2026. It keeps weeks with at least 15 bookings and flags increases above 50% compared with the previous qualifying week for that city. |

## Data model

All relationships below are one-to-many.

| Parent table | Child table and foreign key |
| --- | --- |
| `cities` | `customers.city_id`, `phlebotomists.city_id` |
| `customers` | `orders.customer_id`, `lab_bookings.customer_id`, `consultations.customer_id` |
| `orders` | `order_items.order_id` |
| `products` | `order_items.product_id`, `order_items.substituted_from_product_id` |
| `lab_tests` | `lab_bookings.test_id` |
| `phlebotomists` | `lab_bookings.phlebotomist_id` |

Order value includes fulfilled items only. The database defines pharmacy revenue using delivered orders, lab revenue using collected bookings, and consultation revenue using completed consultations. Lab booking queries get the city from the phlebotomist. The substitution field records the original branded product when a customer accepts a cheaper generic.
