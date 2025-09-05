Use `Marketplace_Management_System`;

CREATE TABLE Users (
    UserID INT PRIMARY KEY AUTO_INCREMENT,
    Name VARCHAR(100) NOT NULL,
    Email VARCHAR(150) NOT NULL UNIQUE,
    Role ENUM('Admin', 'Vendor', 'Customer') NOT NULL
);

INSERT INTO Users (Name, Email, Role) VALUES
('Admin User', 'admin@example.com', 'Admin'),
('Vendor User', 'vendor@example.com', 'Vendor'),
('Customer One', 'customer1@example.com', 'Customer'),
('Customer Two', 'customer2@example.com', 'Customer');
 
CREATE TABLE Vendors (
    VendorID INT PRIMARY KEY AUTO_INCREMENT,
    UserID INT NOT NULL,
    CompanyName VARCHAR(200) NOT NULL,
    Rating DECIMAL(3,2) DEFAULT NULL,
    FOREIGN KEY (UserID) REFERENCES Users(UserID)
);

 
INSERT INTO Vendors (UserID, CompanyName, Rating) VALUES
(2, 'Awesome Electronics', 4.7);
 
CREATE TABLE Products (
    ProductID INT PRIMARY KEY AUTO_INCREMENT,
    VendorID INT NOT NULL,
    Name VARCHAR(200) NOT NULL,
    Price DECIMAL(10,2) NOT NULL,
    StockQty INT NOT NULL DEFAULT 0,
    Category VARCHAR(100) NOT NULL,
    FOREIGN KEY (VendorID) REFERENCES Vendors(VendorID)
);

INSERT INTO Products (VendorID, Name, Price, StockQty, Category) VALUES
(1, 'Smartphone X', 699.99, 30, 'Electronics'),
(1, 'Wireless Earbuds', 149.99, 100, 'Electronics'),
(1, 'Charging Cable', 9.99, 200, 'Accessories');
 
 
CREATE TABLE Orders (
    OrderID INT PRIMARY KEY AUTO_INCREMENT,
    CustomerID INT NOT NULL,
    OrderDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status ENUM('Placed', 'Shipped', 'Delivered', 'Cancelled', 'Returned') NOT NULL DEFAULT 'Placed',
    FOREIGN KEY (CustomerID) REFERENCES Users(UserID)
);

INSERT INTO Orders (CustomerID, OrderDate, Status) VALUES
(3, '2025-09-01 08:00:00', 'Placed'),
(4, '2025-09-02 09:30:00', 'Shipped');
 
CREATE TABLE OrderItems (
    OrderItemID INT PRIMARY KEY AUTO_INCREMENT,
    OrderID INT NOT NULL,
    ProductID INT NOT NULL,
    Quantity INT NOT NULL,
    ItemPrice DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (OrderID) REFERENCES Orders(OrderID),
    FOREIGN KEY (ProductID) REFERENCES Products(ProductID)
);

INSERT INTO OrderItems (OrderID, ProductID, Quantity, ItemPrice) VALUES
(1, 1, 1, 699.99),
(1, 3, 2, 9.99),
(2, 2, 1, 149.99);
 
CREATE TABLE Payments (
    PaymentID INT PRIMARY KEY AUTO_INCREMENT,
    OrderID INT NOT NULL,
    Amount DECIMAL(10,2) NOT NULL,
    Method VARCHAR(50) NOT NULL, 
    Status ENUM('Pending', 'Completed', 'Failed', 'Refunded') NOT NULL DEFAULT 'Pending',
    FOREIGN KEY (OrderID) REFERENCES Orders(OrderID)
);

INSERT INTO Payments (OrderID, Amount, Method, Status) VALUES
(1, 719.97, 'Credit Card', 'Completed'),
(2, 149.99, 'PayPal', 'Pending');
 
CREATE TABLE Reviews (
    ReviewID INT PRIMARY KEY AUTO_INCREMENT,
    ProductID INT NOT NULL,
    CustomerID INT NOT NULL,
    Rating INT CHECK (Rating BETWEEN 1 AND 5),
    Comment TEXT,
    ReviewDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (ProductID) REFERENCES Products(ProductID),
    FOREIGN KEY (CustomerID) REFERENCES Users(UserID)
);

INSERT INTO Reviews (ProductID, CustomerID, Rating, Comment) VALUES
(1, 3, 5, 'Love this phone! Highly recommend.'),
(2, 4, 4, 'Good sound, comfortable fit.');
 
CREATE TABLE Commissions (
    CommissionID INT PRIMARY KEY AUTO_INCREMENT,
    VendorID INT NOT NULL,
    Month DATE NOT NULL, 
    TotalSales DECIMAL(15,2) NOT NULL,
    CommissionAmount DECIMAL(15,2) NOT NULL,
    FOREIGN KEY (VendorID) REFERENCES Vendors(VendorID),
    UNIQUE (VendorID, Month)
);

 
INSERT INTO Commissions (VendorID, Month, TotalSales, CommissionAmount) VALUES
(1, '2025-09-01', 10000.00, 1000.00);
 
 
CREATE TABLE AuditLog (
    LogID INT PRIMARY KEY AUTO_INCREMENT,
    UserID INT NOT NULL,
    Action VARCHAR(100) NOT NULL,     
    TableAffected VARCHAR(100) NOT NULL,
    Timestamp DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (UserID) REFERENCES Users(UserID)
);
 
 
INSERT INTO AuditLog (UserID, Action, TableAffected) VALUES
(1, 'Created Vendor User', 'Users'),
(2, 'Added product Smartphone X', 'Products'),
(3, 'Placed order #1', 'Orders');


SHOW tables;
 
 
--  STORED PROCEDURES



-- 1. PLACE ORDER
DELIMITER //

CREATE PROCEDURE PlaceOrder (
    IN custId INT,
    IN prodId INT,
    IN qty INT
)
BEGIN
    DECLARE stock INT;
    DECLARE price DECIMAL(10,2);
    DECLARE newOrderId INT;

    -- check stock
    SELECT StockQty, Price INTO stock, price
    FROM Products
    WHERE ProductID = prodId;

    IF stock < qty THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not enough stock';
    END IF;

    -- make order
    INSERT INTO Orders (CustomerID) VALUES (custId);
    SET newOrderId = LAST_INSERT_ID();

    -- add item
    INSERT INTO OrderItems (OrderID, ProductID, Quantity, ItemPrice)
    VALUES (newOrderId, prodId, qty, price);

    -- reduce stock
    UPDATE Products
    SET StockQty = StockQty - qty
    WHERE ProductID = prodId;

    -- log it
    INSERT INTO AuditLog (UserID, Action, TableAffected)
    VALUES (custId, CONCAT('Placed order #', newOrderId), 'Orders');
END;
//

DELIMITER ;

SHOW PROCEDURE STATUS WHERE Db = 'Marketplace_Management_System';

CALL PlaceOrder(3, 1, 2);

DROP PROCEDURE IF EXISTS PlaceOrder;

DELIMITER //

CREATE PROCEDURE PlaceOrder (
    IN custId INT,
    IN prodId INT,
    IN qty INT
)
BEGIN
    DECLARE stock INT DEFAULT 0;
    DECLARE price DECIMAL(10,2) DEFAULT 0.00;
    DECLARE newOrderId INT;

    -- Check if product exists and get stock and price
    SELECT StockQty, Price INTO stock, price
    FROM Products
    WHERE ProductID = prodId;

    -- Check if product found
    IF price IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Product not found';
    END IF;

    -- Check stock
    IF stock < qty THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not enough stock';
    END IF;

    -- Create order
    INSERT INTO Orders (CustomerID) VALUES (custId);
    SET newOrderId = LAST_INSERT_ID();

    -- Add order item with price
    INSERT INTO OrderItems (OrderID, ProductID, Quantity, ItemPrice)
    VALUES (newOrderId, prodId, qty, price);

    -- Update stock
    UPDATE Products
    SET StockQty = StockQty - qty
    WHERE ProductID = prodId;

    -- Log action
    INSERT INTO AuditLog (UserID, Action, TableAffected)
    VALUES (custId, CONCAT('Placed order #', newOrderId), 'Orders');
END;
//

DELIMITER ;

 
CALL PlaceOrder(3, 1, 2);

 
 
--  2. Calculate Comissionn
DELIMITER $$

CREATE PROCEDURE CalculateCommission (
    IN p_VendorID INT,
    IN p_Month DATE
)
BEGIN
    DECLARE v_TotalSales DECIMAL(15,2);
    DECLARE v_Commission DECIMAL(15,2);
    DECLARE v_Exists INT;

    -- Calculate total sales
    SELECT SUM(oi.Quantity * oi.ItemPrice)
    INTO v_TotalSales
    FROM OrderItems oi
    JOIN Orders o ON oi.OrderID = o.OrderID
    JOIN Products p ON oi.ProductID = p.ProductID
    WHERE p.VendorID = p_VendorID
      AND DATE_FORMAT(o.OrderDate, '%Y-%m') = DATE_FORMAT(p_Month, '%Y-%m');

    SET v_TotalSales = IFNULL(v_TotalSales, 0);
    SET v_Commission = v_TotalSales * 0.10;

    -- Check if commission row exists
    SELECT COUNT(*) INTO v_Exists
    FROM Commissions
    WHERE VendorID = p_VendorID AND Month = p_Month;

    IF v_Exists > 0 THEN
        -- Update existing commission
        UPDATE Commissions
        SET TotalSales = v_TotalSales, CommissionAmount = v_Commission
        WHERE VendorID = p_VendorID AND Month = p_Month;
    ELSE
        -- Insert new commission
        INSERT INTO Commissions (VendorID, Month, TotalSales, CommissionAmount)
        VALUES (p_VendorID, p_Month, v_TotalSales, v_Commission);
    END IF;
END$$

DELIMITER ;


CALL CalculateCommission(1, '2025-09-01');

 SELECT SUM(oi.Quantity * oi.ItemPrice) AS TotalSales
FROM OrderItems oi
JOIN Orders o ON oi.OrderID = o.OrderID
JOIN Products p ON oi.ProductID = p.ProductID
WHERE p.VendorID = 1
  AND DATE_FORMAT(o.OrderDate, '%Y-%m') = '2025-09';




-- 3. ADD REVWIE STORED PROCEDURE
DELIMITER $$

CREATE PROCEDURE AddReview (
    IN p_CustomerID INT,
    IN p_ProductID INT,
    IN p_Rating INT,
    IN p_Comment TEXT
)
BEGIN
    DECLARE purchaseCount INT;

    -- Check if customer has purchased the product
    SELECT COUNT(*) INTO purchaseCount
    FROM OrderItems oi
    JOIN Orders o ON oi.OrderID = o.OrderID
    WHERE o.CustomerID = p_CustomerID
      AND oi.ProductID = p_ProductID;

    IF purchaseCount = 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Customer has not purchased this product';
    ELSE
        -- Insert review
        INSERT INTO Reviews (ProductID, CustomerID, Rating, Comment)
        VALUES (p_ProductID, p_CustomerID, p_Rating, p_Comment);
    END IF;
END$$

DELIMITER ;

CALL AddReview(3, 1, 5, 'Great product, highly recommend!');

SELECT COUNT(*) AS PurchaseCount
FROM OrderItems oi
JOIN Orders o ON oi.OrderID = o.OrderID
WHERE o.CustomerID = 3
  AND oi.ProductID = 1;

SELECT * FROM Reviews
WHERE ProductID = 1;




-- 3.TRIGGERS:

-- ORDER ITEMS TIGGER-
DELIMITER $$

CREATE TRIGGER trg_OrderItems_BeforeInsert
BEFORE INSERT ON OrderItems
FOR EACH ROW
BEGIN
    DECLARE currentStock INT;

    -- Get current stock of the product
    SELECT StockQty INTO currentStock FROM Products WHERE ProductID = NEW.ProductID;

    IF currentStock < NEW.Quantity THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient stock for product';
    ELSE
        -- Deduct stock
        UPDATE Products
        SET StockQty = StockQty - NEW.Quantity
        WHERE ProductID = NEW.ProductID;
    END IF;
END$$

DELIMITER ;

SELECT StockQty FROM Products WHERE ProductID = 1;

INSERT INTO OrderItems (OrderID, ProductID, Quantity, ItemPrice)
VALUES (1, 1, 5, 699.99);

INSERT INTO OrderItems (OrderID, ProductID, Quantity, ItemPrice)
VALUES (1, 1, 1000, 699.99);



-- 2. Product after update
DELIMITER $$

CREATE TRIGGER Products_AfterUpdate
AFTER UPDATE ON Products
FOR EACH ROW
BEGIN
    IF @currentUserRole IN ('Admin', 'Vendor') THEN
        INSERT INTO AuditLog (UserID, Action, TableAffected)
        VALUES (@currentUserID, CONCAT('Updated product ', OLD.ProductID), 'Products');
    END IF;
END$$

DELIMITER ;


-- 3.REVIEWS TRIGGER-

DELIMITER $$

CREATE TRIGGER Reviews_AfterInsert
AFTER INSERT ON Reviews
FOR EACH ROW
BEGIN
    DECLARE avgRating DECIMAL(3,2);

    SELECT AVG(Rating) INTO avgRating
    FROM Reviews
    WHERE ProductID = NEW.ProductID;

    UPDATE Products
    SET Rating = avgRating
    WHERE ProductID = NEW.ProductID;
END$$

DELIMITER ;


SELECT Rating FROM Products WHERE ProductID = 1;

INSERT INTO Reviews (ProductID, CustomerID, Rating, Comment)
VALUES (1, 3, 4, 'Nice product, good value.');

SELECT * FROM Reviews WHERE ProductID = 1 ORDER BY ReviewDate DESC LIMIT 5;



-- 4. TRANSACTIONS:


-- 1.Wrap order placement and payment in a transaction
DELIMITER $$

CREATE PROCEDURE PlaceOrderWithPayment (
    IN p_CustomerID INT,
    IN p_ProductID INT,
    IN p_Quantity INT,
    IN p_ItemPrice DECIMAL(10,2),
    IN p_PaymentMethod VARCHAR(50)
)
BEGIN
    DECLARE v_Stock INT;
    DECLARE v_OrderID INT;

    START TRANSACTION;

    -- 1. Check stock
    SELECT StockQty INTO v_Stock
    FROM Products
    WHERE ProductID = p_ProductID;

    IF v_Stock < p_Quantity THEN
        ROLLBACK;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Not enough stock';
    END IF;

    -- 2. Insert Order
    INSERT INTO Orders (CustomerID)
    VALUES (p_CustomerID);
    SET v_OrderID = LAST_INSERT_ID();

    -- 3. Insert OrderItem
    INSERT INTO OrderItems (OrderID, ProductID, Quantity, ItemPrice)
    VALUES (v_OrderID, p_ProductID, p_Quantity, p_ItemPrice);

    -- 4. Deduct stock
    UPDATE Products
    SET StockQty = StockQty - p_Quantity
    WHERE ProductID = p_ProductID;

    -- 5. Insert Payment
    INSERT INTO Payments (OrderID, Amount, Method, Status)
    VALUES (v_OrderID, p_Quantity * p_ItemPrice, p_PaymentMethod, 'Completed');

    COMMIT;
END$$

DELIMITER ;

CALL PlaceOrderWithPayment(3, 1, 2, 699.99, 'Credit Card');






-- 2 Wrap commission calculation in a transaction: 


DELIMITER $$

CREATE PROCEDURE CalculateCommissionsForAll(IN p_Month DATE)
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE v_VendorID INT;

    DECLARE cur CURSOR FOR SELECT VendorID FROM Vendors;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

    START TRANSACTION;

    OPEN cur;

    read_loop: LOOP
        FETCH cur INTO v_VendorID;
        IF done THEN
            LEAVE read_loop;
        END IF;

        -- This should fail if duplicate exists, rolling back all
        CALL CalculateCommission(v_VendorID, p_Month);
    END LOOP;

    CLOSE cur;

    COMMIT;
END$$

DELIMITER ;

CALL CalculateCommissionsForAll('2025-09-01');


-- QUERIES:

-- 1. TOP 5 PRODUCTS
SELECT 
    p.Name AS ProductName, SUM(oi.Quantity) AS TotalSold, SUM(oi.Quantity * oi.ItemPrice) AS TotalRevenue
FROM OrderItems oi
JOIN Products p ON oi.ProductID = p.ProductID
GROUP BY oi.ProductID
ORDER BY TotalRevenue DESC
LIMIT 5;


-- 2. VENDOR WISE MONTHLY SALES:
SELECT 
    v.CompanyName, c.Month, c.TotalSales, c.CommissionAmount
FROM Commissions c
JOIN Vendors v ON c.VendorID = v.VendorID
ORDER BY c.Month DESC, c.TotalSales DESC;


-- 3. Customers with Most Orders & Highest Spending
SELECT 
    u.Name AS CustomerName, COUNT(o.OrderID) AS TotalOrders,
    SUM(oi.Quantity * oi.ItemPrice) AS TotalSpent
FROM Users u
JOIN Orders o ON u.UserID = o.CustomerID
JOIN OrderItems oi ON o.OrderID = oi.OrderID
WHERE u.Role = 'Customer'
GROUP BY u.UserID
ORDER BY TotalSpent DESC;



-- 4. Average Rating per Product & Vendor

SELECT 
    v.CompanyName,
    p.Name AS ProductName, ROUND(AVG(r.Rating), 2) AS AvgRating,
    COUNT(r.ReviewID) AS TotalReviews
FROM Reviews r
JOIN Products p ON r.ProductID = p.ProductID
JOIN Vendors v ON p.VendorID = v.VendorID
GROUP BY p.ProductID
ORDER BY AvgRating DESC;
