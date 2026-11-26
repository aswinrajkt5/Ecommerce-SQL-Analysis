CREATE DATABASE assignment_db;
USE assignment_db;

CREATE TABLE ecommerce (
    InvoiceNo VARCHAR(20),
    StockCode VARCHAR(20),
    Description TEXT,
    Quantity INT,
    InvoiceDate DATETIME,
    UnitPrice DECIMAL(12,4),
    CustomerID INT,
    Country VARCHAR(100)
);

SHOW VARIABLES LIKE 'local_infile';
SET GLOBAL local_infile = 1;
USE assignment_db;

LOAD DATA LOCAL INFILE
'C:/mysql_data/data.csv'
INTO TABLE ecommerce
CHARACTER SET latin1
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(@invoice, @stock, @description,
 @qty, @date, @price, @customer, @country)
SET
 InvoiceNo = @invoice,
 StockCode = @stock,
 Description = NULLIF(@description, ''),
 Quantity = NULLIF(@qty, ''),
 InvoiceDate = STR_TO_DATE(
     @date, '%m/%d/%Y %H:%i'
 ),
 UnitPrice = NULLIF(@price, ''),
 CustomerID = NULLIF(@customer, ''),
 Country = @country;
 
 select * from ecommerce;
 
 
            -- BASIC
            
 -- Q1. Total number of transactions
SELECT COUNT(*) AS total_transactions FROM ecommerce;

-- Q2. Number of unique invoices
SELECT COUNT(DISTINCT InvoiceNo) AS unique_invoices FROM ecommerce;

-- Q3. Number of unique products
SELECT COUNT(DISTINCT StockCode) AS unique_products FROM ecommerce;

-- Q4 Number of unique customers
SELECT COUNT(DISTINCT CustomerID) AS unique_customers FROM ecommerce;

-- Q4 DISPLAY ALL UNIQUE COUNTRIES
SELECT COUNT(DISTINCT Country) AS unique_countries FROM ecommerce;

  
         -- INTERMEDIATE

-- Q6 display all transactions from united kingdom
select * from ecommerce where country='united kingdom';

-- Q7 display transactions where unit price is grater than 10
select * from ecommerce where UnitPrice > 10;

-- Q8 find the total quantity of products sold
select sum(Quantity) as total_quantity from ecommerce where quantity > 0;

-- Q9 find avg,min,max, of unit price
select avg(UnitPrice) as avg_price, min(UnitPrice) as min_price, max(UnitPrice) as max_price from ecommerce where unitprice >0;  

-- Q10 calculate total sales amount 
-- sales=quantity*unitprice
select sum(Quantity*UnitPrice) as total_sales from ecommerce where unitprice > 0 and quantity >0;

                  -- ADVANCED

-- Q11 cte to calculate total sales from each country
WITH country_sales AS (SELECT country,
        SUM(Quantity * UnitPrice) AS total_sales
    FROM ecommerce
    WHERE quantity > 0
    AND unitprice > 0
    GROUP BY country
)
SELECT * FROM country_sales WHERE total_sales > 10000;

-- Q12 Customers spending above average
WITH customer_sales AS (
    SELECT CustomerID,
           SUM(Quantity * UnitPrice) AS spending
    FROM ecommerce
    WHERE CustomerID IS NOT NULL
      AND Quantity > 0 AND UnitPrice > 0
    GROUP BY CustomerID
)
SELECT *
FROM customer_sales WHERE spending > (SELECT AVG(spending)FROM customer_sales)ORDER BY spending DESC;

-- Q13 Rank countries by total sales
SELECT Country,
       SUM(Quantity * UnitPrice) AS total_sales,
       RANK() OVER (
           ORDER BY SUM(Quantity * UnitPrice) DESC
       ) AS sales_rank
FROM ecommerce WHERE Quantity > 0 AND UnitPrice > 0 GROUP BY Country;

-- Q14 Top 3 products in each country
WITH product_sales AS (
    SELECT Country, StockCode,
           SUM(Quantity * UnitPrice) AS total_sales
    FROM ecommerce
    WHERE Quantity > 0 AND UnitPrice > 0
    GROUP BY Country, StockCode
),
ranked_products AS (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY Country
               ORDER BY total_sales DESC, StockCode
           ) AS product_rank
    FROM product_sales
)
SELECT * FROM ranked_products WHERE product_rank <= 3 ORDER BY Country, product_rank;

-- Q15 Monthly sales summary using  cte and lag()
WITH monthly_sales AS (
    SELECT DATE_FORMAT(InvoiceDate, '%Y-%m') AS month,
           SUM(Quantity * UnitPrice) AS total_sales
    FROM ecommerce
    WHERE Quantity > 0 AND UnitPrice > 0
    GROUP BY DATE_FORMAT(InvoiceDate, '%Y-%m')
)
SELECT month,
       total_sales,
       LAG(total_sales) OVER (
           ORDER BY month
       ) AS previous_month_sales FROM monthly_sales ORDER BY month;


                -- BUSINESS ANALYSIS
                
-- Q16 Top 5 countries generate the highet by total sales
SELECT Country, SUM(Quantity * UnitPrice) AS total_sales FROM ecommerce WHERE Quantity > 0 AND UnitPrice > 0 GROUP BY Country ORDER BY total_sales DESC LIMIT 5;

-- Q17 Top 10 customers based on total spending
SELECT CustomerID, SUM(Quantity * UnitPrice) AS total_spending FROM ecommerce WHERE CustomerID IS NOT NULL
  AND Quantity > 0 AND UnitPrice > 0
GROUP BY CustomerID ORDER BY total_spending DESC LIMIT 10;

-- Q18 Top 10 products generate the highest revenue
SELECT StockCode, MAX(Description) AS product_name, SUM(Quantity * UnitPrice) AS revenue FROM ecommerce
WHERE Quantity > 0 AND UnitPrice > 0
GROUP BY StockCode ORDER BY revenue DESC LIMIT 10;

-- Q19. identify the month with highest revenue and monthly sales change
WITH monthly_sales AS (
    SELECT DATE_FORMAT(InvoiceDate, '%Y-%m') AS month,
           SUM(Quantity * UnitPrice) AS revenue
    FROM ecommerce
    WHERE Quantity > 0 AND UnitPrice > 0
    GROUP BY DATE_FORMAT(InvoiceDate, '%Y-%m')
),
sales_comparison AS (
    SELECT month,
           revenue,
           LAG(revenue) OVER (
               ORDER BY month
           ) AS previous_revenue
    FROM monthly_sales
)
SELECT month,
       revenue,
       previous_revenue,
       revenue - previous_revenue AS sales_change,
       ROUND(
           (revenue - previous_revenue)
           / NULLIF(previous_revenue, 0) * 100, 2
       ) AS growth_percentage
FROM sales_comparison
ORDER BY revenue DESC;

-- Q20. Three Business Insights
/*
1 Country Analysis
   The United Kingdom has the highest sales revenue. So, the company should focus more on this country to improve its business.
2 Customer Analysis
   Customers who spend more money are important to the company. The company can attract them by providing special offers and discounts.
3 Product Analysis
   Products that generate more revenue should be kept in sufficient stock. The company can also promote these products to increase sales
*\
