/*
1. Top sellers across the business. List the top 5 products by total revenue, counting both retail
sales and parts used on service tickets. Show the product name, units sold, units installed, and
total revenue.
*/
SELECT p.Name,
       COALESCE(li.UnitsSold, 0) AS UnitsSold,
       COALESCE(sp.UnitsInstalled, 0) AS UnitsInstalled,
       COALESCE(li.RetailRevenue, 0) + COALESCE(sp.ServiceRevenue, 0) AS Revenue
FROM PRODUCTS p
LEFT JOIN (SELECT ProductID, SUM(Quantity) AS UnitsSold,
                  SUM(Quantity * UnitPriceCharged) AS RetailRevenue
           FROM LINE_ITEMS GROUP BY ProductID) li ON p.ProductID = li.ProductID
LEFT JOIN (SELECT ProductID, SUM(Quantity) AS UnitsInstalled,
                  SUM(Quantity * UnitPriceCharged) AS ServiceRevenue
           FROM SERVICE_PARTS GROUP BY ProductID) sp ON p.ProductID = sp.ProductID
ORDER BY Revenue DESC
LIMIT 5;

+----------------------------+-----------+----------------+---------+
| Name                       | UnitsSold | UnitsInstalled | Revenue |
+----------------------------+-----------+----------------+---------+
| Specialized Rockhopper     |         6 |              0 | 5399.94 |
| Trek FX 2 Disc             |         4 |              0 | 3199.96 |
| Cannondale Quick 4         |         2 |              0 | 1850.00 |
| SRAM Rival Rear Derailleur |         2 |              2 |  516.00 |
| Giro Register MIPS         |         6 |              0 |  479.70 |
+----------------------------+-----------+----------------+---------+
5 rows in set (0.003 sec)
/*
2. Mechanic workload. For every mechanic, show the number of tickets not yet picked up and the
total labor charged on tickets received during a 90-day period of your choice (state the dates
you used). Mechanics with no tickets in that period must still appear, with zeros.
*/
-- The 90-day period used is 2025-09-01 through 2025-11-30.
SELECT e.Name,
       (SELECT COUNT(*) FROM SERVICE_TICKETS st
        WHERE st.EmployeeID = e.EmployeeID
          AND st.Status <> 'Picked Up'
          AND st.TicketDate BETWEEN '2025-09-01' AND '2025-11-30') AS NotPickedUp,
       COALESCE((SELECT SUM(li.LaborPriceCharged)
                 FROM SERVICE_TICKETS st
                 JOIN LABOR_ITEMS li ON li.ServiceTicketID = st.ServiceTicketID
                 WHERE st.EmployeeID = e.EmployeeID
                   AND st.TicketDate BETWEEN '2025-09-01' AND '2025-11-30'), 0) AS TotalLaborCharged
FROM EMPLOYEES e
WHERE TRIM(e.Role) = 'Mechanic';

+--------------+-------------+-------------------+
| Name         | NotPickedUp | TotalLaborCharged |
+--------------+-------------+-------------------+
| Eli Thompson |           2 |            250.00 |
| Jack Wilson  |           0 |              0.00 |
| Caleb Young  |           2 |            275.00 |
+--------------+-------------+-------------------+
3 rows in set (0.005 sec)
/*
3. Reorder report. List every product at or below its reorder point. For each one, show the
quantity on hand, the reorder point, the supplier with the lowest wholesale price for that
product, that price, and that supplier's lead time. If two suppliers tie for the lowest price, list
both.
*/
SELECT p.Name, p.InventoryCount, p.ReorderPoint, s.Name AS Supplier, pd.WholesalePrice, pd.LeadTime
FROM PRODUCTS p
JOIN PRODUCT_DETAILS pd ON pd.ProductID = p.ProductID
JOIN SUPPLIERS s ON s.SupplierID = pd.SupplierID
WHERE p.InventoryCount <= p.ReorderPoint
  AND pd.WholesalePrice = (SELECT MIN(pd2.WholesalePrice)
                           FROM PRODUCT_DETAILS pd2
                           WHERE pd2.ProductID = p.ProductID)
ORDER BY p.Name, s.Name;

+------------------------+----------------+--------------+----------------------+----------------+-------------------+
| Name                   | InventoryCount | ReorderPoint | Supplier             | WholesalePrice | LeadTime          |
+------------------------+----------------+--------------+----------------------+----------------+-------------------+
| KMC X10 Chain          |              4 |            5 | Northstar Bicycle Co |          16.00 | 3-5 business days |
| Salsa Journeyer Claris |              1 |            1 | Summit Cycle Supply  |         980.00 | 5-7 business days |
| Shimano Deore 10-speed |              3 |            4 | Summit Cycle Supply  |          38.00 | 1-2 weeks         |
| Shimano HG Cassette    |              3 |            3 | Northstar Bicycle Co |          35.00 | 1-2 weeks         |
| Shimano HG Cassette    |              3 |            3 | Summit Cycle Supply  |          35.00 | 5-7 business days |
| SRAM NX Chain          |              5 |            6 | Northstar Bicycle Co |          18.50 | 5-7 business days |
| SRAM NX Chain          |              5 |            6 | Summit Cycle Supply  |          18.50 | 3-5 business days |
+------------------------+----------------+--------------+----------------------+----------------+-------------------+
7 rows in set (0.007 sec)

/*
4. Customer service history. Given a customer's email address, list each of their bikes and every
service ticket for it, with the ticket's total labor, total parts, and grand total. Run the query for a
customer who owns at least two bikes. Be careful: joining a ticket to both its labor lines and its
parts lines in one step can double-count. Check your totals by hand for at least one ticket.
*/
-- Customer run: luna.flores@example.com
WITH ticket_totals AS (
    SELECT st.ServiceTicketID,
           COALESCE(SUM(sm.ServiceCost), 0) AS TotalLabor,
           COALESCE((SELECT SUM(sp.Quantity * sp.UnitPriceCharged)
                     FROM SERVICE_PARTS sp
                     WHERE sp.ServiceTicketID = st.ServiceTicketID), 0) AS TotalParts
    FROM SERVICE_TICKETS st
    LEFT JOIN LABOR_ITEMS li ON li.ServiceTicketID = st.ServiceTicketID
    LEFT JOIN SERVICE_MENU sm ON sm.ServiceType = li.ServiceType
    GROUP BY st.ServiceTicketID
)
SELECT cb.Make, cb.Model, cb.Year, cb.FrameSerialNumber,
       st.ServiceTicketID, st.TicketDate, st.Status,
       COALESCE(tt.TotalLabor, 0) AS TotalLabor,
       COALESCE(tt.TotalParts, 0) AS TotalParts,
       COALESCE(tt.TotalLabor, 0) + COALESCE(tt.TotalParts, 0) AS GrandTotal
FROM CUSTOMERS c
JOIN CUSTOMER_BIKES cb ON cb.CustomerID = c.CustomerID
LEFT JOIN SERVICE_TICKETS st ON st.FrameSerialNumber = cb.FrameSerialNumber
LEFT JOIN ticket_totals tt ON tt.ServiceTicketID = st.ServiceTicketID
WHERE c.Email = 'luna.flores@example.com'
ORDER BY cb.Model, st.TicketDate;

+-------------+---------------+------+--------------------------------------+--------------------------------------+------------+------------------+------------+------------+------------+
| Make        | Model         | Year | FrameSerialNumber                    | ServiceTicketID                      | TicketDate | Status           | TotalLabor | TotalParts | GrandTotal |
+-------------+---------------+------+--------------------------------------+--------------------------------------+------------+------------------+------------+------------+------------+
| Specialized | Como 3.0      | 2023 | 4fbe052e-d313-11f1-ae27-2efbf3352426 | 4fc60be2-d313-11f1-ae27-2efbf3352426 | 2025-07-19 | Ready for Pickup |      85.00 |      74.99 |     159.99 |
| Giant       | Escape 2 Disc | 2021 | 4fbe068f-d313-11f1-ae27-2efbf3352426 | NULL                                 | NULL       | NULL             |       0.00 |       0.00 |       0.00 |
+-------------+---------------+------+--------------------------------------+--------------------------------------+------------+------------------+------------+------------+------------+
2 rows in set (0.008 sec)

/*
5. Overdue repairs. List every service ticket whose work is late: the status is Received, In Progress,
or Waiting on Parts, and today is after the promised-by date. Show the ticket number, the
customer, the bike, the assigned mechanic, the promised-by date, the status, and the number of
days overdue as of today. List the most overdue tickets first, and state the date you ran the
query.
*/
-- Query run date: 2026-12-02.
SELECT st.ServiceTicketID AS TicketNumber,CONCAT(c.FirstName, ' ', c.LastName) AS Customer, CONCAT(cb.Make, ' ', cb.Model) AS Bike,
       m.Name AS Mechanic,
       st.ExpectedDeliveryDate AS PromisedByDate,
       st.Status,
       DATEDIFF(CURDATE(), st.ExpectedDeliveryDate) AS DaysOverdue
FROM SERVICE_TICKETS st
JOIN CUSTOMER_BIKES cb ON cb.FrameSerialNumber = st.FrameSerialNumber
JOIN CUSTOMERS c ON c.CustomerID = cb.CustomerID
JOIN EMPLOYEES m ON m.EmployeeID = st.EmployeeID
WHERE st.Status IN ('Received', 'In Progress', 'Waiting on Parts')
  AND CURDATE() > st.ExpectedDeliveryDate
ORDER BY DaysOverdue DESC, st.ExpectedDeliveryDate;

+--------------------------------------+----------------+------------------------------+--------------+----------------+------------------+-------------+
| TicketNumber                         | Customer       | Bike                         | Mechanic     | PromisedByDate | Status           | DaysOverdue |
+--------------------------------------+----------------+------------------------------+--------------+----------------+------------------+-------------+
| 4fc55224-d313-11f1-ae27-2efbf3352426 | Andrew Fong    | Trek Marlin 7                | Eli Thompson | 2025-01-03     | Received         |         698 |
| 4fc56618-d313-11f1-ae27-2efbf3352426 | Alex Fabian    | Giant Escape 2 Disc          | Jack Wilson  | 2025-01-04     | In Progress      |         697 |
| 4fc5db55-d313-11f1-ae27-2efbf3352426 | Harper Ward    | Specialized Allez            | Eli Thompson | 2025-01-15     | Waiting on Parts |         686 |
| 4fc62ae2-d313-11f1-ae27-2efbf3352426 | Benjamin Sun   | Specialized Sirrus X 2.0     | Jack Wilson  | 2025-01-25     | Waiting on Parts |         676 |
| 4fc5fea6-d313-11f1-ae27-2efbf3352426 | Charlotte Bell | Giant Roam 4                 | Jack Wilson  | 2025-02-19     | In Progress      |         651 |
| 4fc56ebb-d313-11f1-ae27-2efbf3352426 | Benjamin Sun   | Specialized Sirrus X 2.0     | Caleb Young  | 2025-03-05     | Waiting on Parts |         637 |
| 4fc59d8d-d313-11f1-ae27-2efbf3352426 | Ethan Kim      | Specialized Rockhopper Sport | Jack Wilson  | 2025-03-10     | Waiting on Parts |         632 |
| 4fc5b744-d313-11f1-ae27-2efbf3352426 | Amelia Ross    | Trek Verve 2 Disc            | Jack Wilson  | 2025-04-13     | Received         |         598 |
| 4fc5f84a-d313-11f1-ae27-2efbf3352426 | James Cooper   | Trek FX 1 Disc               | Eli Thompson | 2025-04-18     | Received         |         593 |
| 4fc58b51-d313-11f1-ae27-2efbf3352426 | Oliver Reed    | Trek Domane AL 2             | Caleb Young  | 2025-06-08     | Received         |         542 |
| 4fc60669-d313-11f1-ae27-2efbf3352426 | Benjamin Wood  | Marin Bobcat Trail 4         | Caleb Young  | 2025-06-20     | Waiting on Parts |         530 |
| 4fc59220-d313-11f1-ae27-2efbf3352426 | Mia Foster     | Giant Talon 1                | Eli Thompson | 2025-07-09     | In Progress      |         511 |
| 4fc61b2c-d313-11f1-ae27-2efbf3352426 | Andrew Fong    | Trek Marlin 7                | Caleb Young  | 2025-09-23     | Received         |         435 |
| 4fc62338-d313-11f1-ae27-2efbf3352426 | Alex Fabian    | Giant Escape 2 Disc          | Eli Thompson | 2025-10-24     | In Progress      |         404 |
| 4fc5c900-d313-11f1-ae27-2efbf3352426 | Mason Rivera   | Giant Contend AR 3           | Caleb Young  | 2025-12-14     | In Progress      |         353 |
+--------------------------------------+----------------+------------------------------+--------------+----------------+------------------+-------------+
15 rows in set (0.022 sec)

/*
6. Service-only customers. List the customers who have had at least one bike serviced but have
never made a retail purchase. MSW wants to send these customers a coupon for the showroom.
*/
SELECT c.CustomerID, c.FirstName, c.LastName, c.Email
FROM CUSTOMERS c
WHERE EXISTS (
    SELECT 1
    FROM CUSTOMER_BIKES cb
    JOIN SERVICE_TICKETS st ON st.FrameSerialNumber = cb.FrameSerialNumber
    WHERE cb.CustomerID = c.CustomerID
)
AND NOT EXISTS (SELECT 1 FROM RETAIL_SALES rs WHERE rs.CustomerID = c.CustomerID)
ORDER BY c.LastName, c.FirstName;
+--------------------------------------+-----------+------------+-----------------------------+
| CustomerID                           | FirstName | LastName   | Email                       |
+--------------------------------------+-----------+------------+-----------------------------+
| 4fbcc552-d313-11f1-ae27-2efbf3352426 | Leo       | Brotelande | guess.something@example.com |
| 4fbcc4d6-d313-11f1-ae27-2efbf3352426 | Arthur    | Leywin     | something.guess@example.com |
+--------------------------------------+-----------+------------+-----------------------------+
2 rows in set (0.007 sec)
/*
7. Your choice (1). Write a query that answers a business question you think MSW would care
about, using a subquery or a common table expression (CTE). State the question in one
sentence
*/
-- Question: Which five customers generated the most service revenue, including both labor and parts?
WITH labor_revenue AS (
    SELECT st.ServiceTicketID, st.FrameSerialNumber,
           SUM(sm.ServiceCost) AS LaborRevenue
    FROM SERVICE_TICKETS st
    JOIN LABOR_ITEMS li ON li.ServiceTicketID = st.ServiceTicketID
    JOIN SERVICE_MENU sm ON sm.ServiceType = li.ServiceType
    GROUP BY st.ServiceTicketID, st.FrameSerialNumber
),
parts_revenue AS (
    SELECT ServiceTicketID, SUM(Quantity * UnitPriceCharged) AS PartsRevenue
    FROM SERVICE_PARTS
    GROUP BY ServiceTicketID
),
ticket_revenue AS (
    SELECT cb.CustomerID,
           COALESCE(lr.LaborRevenue, 0) + COALESCE(pr.PartsRevenue, 0) AS ServiceRevenue
    FROM SERVICE_TICKETS st
    JOIN CUSTOMER_BIKES cb ON cb.FrameSerialNumber = st.FrameSerialNumber
    LEFT JOIN labor_revenue lr ON lr.ServiceTicketID = st.ServiceTicketID
    LEFT JOIN parts_revenue pr ON pr.ServiceTicketID = st.ServiceTicketID
)
SELECT c.FirstName, c.LastName, c.Email,
       SUM(tr.ServiceRevenue) AS TotalServiceRevenue
FROM ticket_revenue tr
JOIN CUSTOMERS c ON c.CustomerID = tr.CustomerID
GROUP BY c.CustomerID, c.FirstName, c.LastName, c.Email
ORDER BY TotalServiceRevenue DESC
LIMIT 5;

+-----------+----------+---------------------------+---------------------+
| FirstName | LastName | Email                     | TotalServiceRevenue |
+-----------+----------+---------------------------+---------------------+
| Mason     | Rivera   | mason.rivera@example.com  |              389.98 |
| Noah      | Patel    | noah.patel@example.com    |              348.00 |
| Andrew    | Fong     | andrew.fong@example.com   |              334.99 |
| Henry     | Murphy   | henry.murphy@example.com  |              334.98 |
| Lucas     | Bennett  | lucas.bennett@example.com |              318.00 |
+-----------+----------+---------------------------+---------------------+
5 rows in set (0.003 sec)

/*
Your choice (2). Write a second business query that uses GROUP BY with HAVING or a window
function (e.g., RANK, ROW_NUMBER, or a running SUM). State the question in one sentence
*/
-- Question: Which mechanics currently have at least five open service tickets?
SELECT e.Name AS Mechanic,
       COUNT(*) AS OpenTickets
FROM EMPLOYEES e
JOIN SERVICE_TICKETS st ON st.EmployeeID = e.EmployeeID
WHERE st.Status <> 'Picked Up'
GROUP BY e.EmployeeID, e.Name
HAVING COUNT(*) >= 5
ORDER BY OpenTickets DESC, e.Name;

+--------------+-------------+
| Mechanic     | OpenTickets |
+--------------+-------------+
| Caleb Young  |           8 |
| Eli Thompson |           7 |
| Jack Wilson  |           6 |
+--------------+-------------+
3 rows in set (0.004 sec)